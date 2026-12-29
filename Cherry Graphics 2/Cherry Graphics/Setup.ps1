# Cherry Graphics setup. Run by "INSTALL CHERRY GRAPHICS.bat".
#  1. Finds your Dirt Town folder.
#  2. Copies this "Cherry Graphics" folder into it.
#  3. Puts a "Dirt Town - Cherry Graphics" icon on your desktop.
#  4. Starts the game with the menu.
# It downloads nothing and changes no Windows settings.
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Windows.Forms, PresentationFramework
function Say($text) { [void][System.Windows.MessageBox]::Show($text, 'Cherry Graphics') }

try {
    $here = $PSScriptRoot
    $game = ''
    # Already inside the game folder?
    if (Test-Path -LiteralPath (Join-Path (Split-Path $here -Parent) 'dirttown.exe')) { $game = Split-Path $here -Parent }
    if (-not $game) {
        # Ask Steam where its games are.
        $steam = (Get-ItemProperty -Path 'HKCU:\Software\Valve\Steam' -ErrorAction SilentlyContinue).SteamPath
        $places = @()
        if ($steam) {
            $places += $steam
            $list = Join-Path $steam 'steamapps\libraryfolders.vdf'
            if (Test-Path -LiteralPath $list) {
                foreach ($m in [regex]::Matches([System.IO.File]::ReadAllText($list), '"path"\s+"([^"]+)"')) { $places += ($m.Groups[1].Value -replace '\\\\', '\') }
            }
        }
        foreach ($p in $places) {
            $try = Join-Path $p 'steamapps\common\Dirt Town'
            if (Test-Path -LiteralPath (Join-Path $try 'dirttown.exe')) { $game = $try; break }
        }
    }
    if (-not $game) {
        Say 'Could not find Dirt Town. On the next screen, click dirttown.exe in your game folder.'
        $pick = New-Object System.Windows.Forms.OpenFileDialog
        $pick.Filter = 'Dirt Town|dirttown.exe'
        if ($pick.ShowDialog() -ne 'OK') { exit }
        $game = Split-Path $pick.FileName -Parent
    }
    if (@(Get-Process -Name dirttown -ErrorAction SilentlyContinue).Count -gt 0) { Say 'Dirt Town is open. Close it, then run this again.'; exit }

    # Close an older Cherry menu if one is still running.
    try {
        foreach ($p in @(Get-CimInstance Win32_Process -ErrorAction SilentlyContinue | Where-Object { $_.Name -eq 'powershell.exe' -and $_.ProcessId -ne $PID -and $_.CommandLine -like '*Overlay.ps1*' })) {
            Stop-Process -Id $p.ProcessId -Force -ErrorAction SilentlyContinue
        }
    } catch { }

    $home2 = Join-Path $game 'Cherry Graphics'
    if ($home2.TrimEnd('\') -ne $here.TrimEnd('\')) {
        if (-not (Test-Path -LiteralPath $home2)) { [void](New-Item -ItemType Directory -Path $home2) }
        foreach ($f in Get-ChildItem -LiteralPath $here) { Copy-Item -LiteralPath $f.FullName -Destination $home2 -Recurse -Force }
    }

    # The desktop icon.
    $menu = Join-Path $home2 'Overlay.ps1'
    $run = '-NoProfile -STA -ExecutionPolicy Bypass -WindowStyle Hidden -File "' + $menu + '" -Play'
    $exe = Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe'
    $icon = $true
    try {
        $link = (New-Object -ComObject WScript.Shell).CreateShortcut((Join-Path ([Environment]::GetFolderPath('Desktop')) 'Dirt Town - Cherry Graphics.lnk'))
        $link.TargetPath = $exe
        $link.Arguments = $run
        $link.WorkingDirectory = $game
        $link.IconLocation = (Join-Path $game 'dirttown.exe') + ',0'
        $link.WindowStyle = 7
        $link.Save()
    } catch { $icon = $false }

    if ($icon) { Say "Done!`n`nThere is now a 'Dirt Town - Cherry Graphics' icon on your desktop. Use it to play.`n`nClick OK to start the game. The menu opens with it." }
    else { Say "Done, but the desktop icon could not be made. Double click INSTALL CHERRY GRAPHICS again to play.`n`nClick OK to start the game. The menu opens with it." }
    Start-Process -FilePath $exe -ArgumentList $run -WorkingDirectory $game -WindowStyle Hidden
} catch {
    Say "It did not install.`n`n$($_.Exception.Message)"
}
