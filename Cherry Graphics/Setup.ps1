# Cherry Graphics setup. Run by "INSTALL CHERRY GRAPHICS.bat".
#  1. Finds your Dirt Town folder.
#  2. Copies this "Cherry Graphics" folder into it.
#  3. Copies the live helper next to dirttown.exe, so changes show without a restart.
#  4. Puts a "Dirt Town - Cherry Graphics" icon on your desktop.
#  5. Starts the game with the menu.
# It downloads nothing and changes no Windows or Steam settings.
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Windows.Forms, PresentationFramework
function Say($text) { [void][System.Windows.MessageBox]::Show($text, 'Cherry Graphics') }
function Ask($text) { return [string][System.Windows.MessageBox]::Show($text, 'Cherry Graphics', 'OKCancel') -eq 'OK' }

# Every place Dirt Town could be, best guess first.
function Get-Places($here) {
    Split-Path $here -Parent                                                   # already inside the game folder
    foreach ($p in @(Get-Process -Name dirttown -ErrorAction SilentlyContinue)) { try { Split-Path $p.Path -Parent } catch { } }
    $steam = @()
    foreach ($k in 'HKCU:\Software\Valve\Steam', 'HKLM:\SOFTWARE\WOW6432Node\Valve\Steam') {
        $r = Get-ItemProperty -Path $k -ErrorAction SilentlyContinue
        if ($r.SteamPath) { $steam += $r.SteamPath }
        if ($r.InstallPath) { $steam += $r.InstallPath }
    }
    foreach ($s in $steam) {
        Join-Path $s 'steamapps\common\Dirt Town'
        $list = Join-Path $s 'steamapps\libraryfolders.vdf'
        if (Test-Path -LiteralPath $list) {
            foreach ($m in [regex]::Matches([System.IO.File]::ReadAllText($list), '"path"\s+"([^"]+)"')) { ($m.Groups[1].Value -replace '\\\\', '\') + '\steamapps\common\Dirt Town' }
        }
    }
    foreach ($d in @(Get-PSDrive -PSProvider FileSystem -ErrorAction SilentlyContinue)) {
        foreach ($f in 'SteamLibrary', 'Steam', 'Games\Steam', 'Games\SteamLibrary', 'Program Files (x86)\Steam') { "$($d.Root.TrimEnd('\'))\$f\steamapps\common\Dirt Town" }
    }
}

try {
    $here = $PSScriptRoot
    $game = ''
    foreach ($p in @(Get-Places $here)) { if ($p -and (Test-Path -LiteralPath "$p\dirttown.exe" -ErrorAction SilentlyContinue)) { $game = $p; break } }
    if (-not $game) {
        Say 'Could not find Dirt Town. On the next screen, click dirttown.exe in your game folder.'
        $pick = New-Object System.Windows.Forms.OpenFileDialog
        $pick.Filter = 'Dirt Town|dirttown.exe'
        if ($pick.ShowDialog() -ne 'OK') { exit }
        $game = Split-Path $pick.FileName -Parent
    }
    # Did it all arrive? A half unpacked zip or a virus scanner can leave some out.
    $lost = @()
    foreach ($line in Get-Content -LiteralPath (Join-Path $here 'checksums.txt')) {
        if ($line -notmatch '^[0-9a-f]{64}  (.+)$') { continue }
        $name = $Matches[1]
        if (Test-Path -LiteralPath (Join-Path $here $name)) { continue }
        if ($name -notlike 'live\*') { $lost += $name }
    }
    if ($lost.Count -gt 0) { Say "Some files are missing ($($lost.Count), like $($lost[0])).`n`nDownload the zip again, right click it, pick Extract All, then run this again."; exit }

    while (@(Get-Process -Name dirttown -ErrorAction SilentlyContinue).Count -gt 0) {
        if (-not (Ask 'Dirt Town is open. Save and close it, then click OK to carry on.')) { exit }
        Start-Sleep -Seconds 2
    }

    # Close an older Cherry menu if one is still running.
    try {
        foreach ($p in @(Get-CimInstance Win32_Process -ErrorAction SilentlyContinue | Where-Object { $_.Name -eq 'powershell.exe' -and $_.ProcessId -ne $PID -and $_.CommandLine -like '*Overlay.ps1*' })) {
            Stop-Process -Id $p.ProcessId -Force -ErrorAction SilentlyContinue
        }
    } catch { }

    # The files. Your settings and the game's saved originals are left alone.
    $home2 = Join-Path $game 'Cherry Graphics'
    if ($home2.TrimEnd('\') -ne $here.TrimEnd('\')) {
        if (-not (Test-Path -LiteralPath $home2)) { [void](New-Item -ItemType Directory -Path $home2) }
        foreach ($f in Get-ChildItem -LiteralPath $here) { Copy-Item -LiteralPath $f.FullName -Destination $home2 -Recurse -Force }
    }
    try { Get-ChildItem -LiteralPath $home2 -Recurse -File | Unblock-File -ErrorAction SilentlyContinue } catch { }

    # The live helper. Never write over a file of that name that is not Cherry's.
    $helperOk = Test-Path -LiteralPath (Join-Path $home2 'live\WinPixEventRuntime.dll')
    if ($helperOk) {
        try {
            $helper = Join-Path $game 'WinPixEventRuntime.dll'
            $mine = $true
            if (Test-Path -LiteralPath $helper) { $mine = [System.Text.Encoding]::ASCII.GetString([System.IO.File]::ReadAllBytes($helper)).Contains('CherryGraphicsLive') }
            if ($mine) {
                Copy-Item -LiteralPath (Join-Path $home2 'live\WinPixEventRuntime.dll') -Destination $helper -Force
                try { Unblock-File -LiteralPath $helper } catch { }
                # Left behind if the game closed badly once. It keeps the helper off.
                $off = Join-Path $home2 'live off.txt'
                if (Test-Path -LiteralPath $off) { Remove-Item -LiteralPath $off -Force }
            } else { $helperOk = $false }
        } catch { $helperOk = $false }
    }

    # The desktop icon.
    $menu = Join-Path $home2 'Overlay.ps1'
    $run = '-NoProfile -STA -ExecutionPolicy Bypass -WindowStyle Hidden -File "' + $menu + '" -Play'
    $icon = $true
    try {
        $exe = Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe'
        $link = (New-Object -ComObject WScript.Shell).CreateShortcut((Join-Path ([Environment]::GetFolderPath('Desktop')) 'Dirt Town - Cherry Graphics.lnk'))
        $link.TargetPath = $exe
        $link.Arguments = $run
        $link.WorkingDirectory = $game
        $link.IconLocation = (Join-Path $game 'dirttown.exe') + ',0'
        $link.WindowStyle = 7
        $link.Save()
    } catch { $icon = $false }

    $words = "All done!`n`n"
    if ($icon) { $words += "From now on, start the game with the new 'Dirt Town - Cherry Graphics' icon on your desktop." }
    else { $words += 'The desktop icon could not be made. Double click INSTALL CHERRY GRAPHICS again to play.' }
    $words += "`n`nIn the game, Ctrl + F10 opens the menu."
    if (-not $helperOk) { $words += "`n`nThe live helper could not go in, so changes need a game restart to show. Everything else works." }
    Say "$words`n`nClick OK to start the game."
    Start-Process -FilePath $exe -ArgumentList $run -WorkingDirectory $game -WindowStyle Hidden
} catch {
    Say "It did not install.`n`n$($_.Exception.Message)`n`nSend Cherry a picture of this."
}
