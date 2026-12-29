# ====================================================================
#  CHERRY GRAPHICS - OVERLAY 
#
#  A small panel that opens on top of Dirt Town. Ctrl + F10 shows and
#  hides it. All it does is copy shader files between this folder and the
#  game's own "shaders" folder. Your original files are kept in "backup".
#
#  It does NOT download anything, go online, change Windows settings, ask
#  for admin, read what you type, or change anything outside your Dirt
#  Town folder. It looks at whether the game is running so it can open
#  and close with it. Only the Restart button asks the game to close.
#  This is plain text: open it in Notepad to read all of it.
# ====================================================================

param([switch]$WithGame, [switch]$Play)
if ($Play) { $WithGame = $true }

# The key that opens it: Ctrl + this key. 0x79 is F10, 0x78 is F9, 0x77 is F8.
$KeyCode = 0x79
$KeyName = 'Ctrl + F10'

# Keeps a short log in this folder, and shows any error in a box.
$LogFile = Join-Path $PSScriptRoot 'overlay log.txt'
function Write-Log($text) {
    try { Add-Content -LiteralPath $LogFile -Encoding ASCII -Value "$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')  $text" } catch { }
}
trap {
    $words = "$($_.Exception.Message) (line $($_.InvocationInfo.ScriptLineNumber))"
    Write-Log "ERROR $words"
    try { [void][System.Windows.MessageBox]::Show("The menu could not open.`n`n$words", 'Cherry Graphics') } catch { }
    exit 1
}
Write-Log "start, PowerShell $($PSVersionTable.PSVersion), with game: $WithGame"

# Do not sit inside this folder, or Windows will not let you delete it.
[Environment]::CurrentDirectory = [System.IO.Path]::GetTempPath()

$ProgressPreference = 'SilentlyContinue'
Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase

# Starts Dirt Town through Steam, the same as pressing Play.
function Start-Game {
    $folder = Split-Path $PSScriptRoot -Parent
    $id = ''
    foreach ($f in Get-ChildItem -Path (Join-Path $folder '..\..\appmanifest_*.acf') -ErrorAction SilentlyContinue) {
        $text = [System.IO.File]::ReadAllText($f.FullName)
        if ($text -match '"installdir"\s+"([^"]+)"' -and $Matches[1] -eq (Split-Path $folder -Leaf)) { $id = $f.BaseName -replace '\D', '' }
    }
    $file = Join-Path $folder 'steam_appid.txt'
    if (-not $id -and (Test-Path -LiteralPath $file)) { $id = ([System.IO.File]::ReadAllText($file)) -replace '\D', '' }
    Write-Log "starting the game, id $id"
    if ($id) { Start-Process "steam://rungameid/$id" }
    else { [void][System.Windows.MessageBox]::Show('Ready. Now start Dirt Town from Steam.', 'Cherry Graphics') }
}

# Only one overlay at a time.
$first = $false
$mutex = New-Object System.Threading.Mutex($true, 'CherryGraphicsOverlay2', [ref]$first)
if (-not $first) {
    if ($Play) { Start-Game }
    if ($WithGame) { exit }
    [void][System.Windows.MessageBox]::Show("The overlay is already running. Press $KeyName to open it.", 'Cherry Graphics')
    exit
}

# Four normal Windows calls: listen for one key combo, and give the
# keyboard back to the game when the panel is hidden.
Add-Type -Namespace Cherry -Name Win -MemberDefinition @'
[DllImport("user32.dll")] public static extern bool RegisterHotKey(IntPtr window, int id, uint modifiers, uint key);
[DllImport("user32.dll")] public static extern bool UnregisterHotKey(IntPtr window, int id);
[DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
[DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr window);
'@

$Here    = $PSScriptRoot
$Game    = Split-Path $Here -Parent
$Shaders = Join-Path $Game 'shaders'

# The game's own shaders, by fingerprint (SHA-256). This is how it knows
# the game version is right, and which files are yours to back up.
$Own = @{
    'bloom_down_fs.dxil' = '30923ED49A29DF31CBB38C0E9A32D39D4FC02238475EDE1A88FA78C4CAA2AE80'
    'clod_fs.dxil' = 'FFFF504D3ABE85FF965C347BE6159C801F6A39AB67EAF9CCB28C5763CB3E205B'
    'clump_vs.dxil' = 'D66736DA68A533B070DDE302485BE9F848003C8FC546F8E5877C7C004ED31516'
    'composite_fs.dxil' = 'FFB70E64AA77AD1945640D46EA9843F8D2C9257AFD5D62BDD14D83D7B024BA66'
    'fxaa_fs.dxil' = '62FA7CCEB504A8622C3DBF7F6FCC883F9BCAE8C05AD096822E4DF96F3AD8892F'
    'grain_fs.dxil' = '2E4AFAD0135469F35CCA385361C11F5206FC040B9A71F02D0AA205A59BC35003'
    'grain_vs.dxil' = 'D0CE132A929B37333A26FDBD5D3CD40A99D0FC73379165856EC0103A84807798'
    'grass_fs.dxil' = '375281233ECE6DDFE8486BA9ECD7DEB580FA7603EF2DBDF54397F4B0C7284966'
    'grass_tuft_fs.dxil' = '0BBF320D322A524257F80F0B395958AB5F26C800D2C9F82A1A89DBA16C73B9D4'
    'grass_vs.dxil' = 'DB21376BE4A5396D688DFAC609F9A954E217ECB7916EEFC3658A59A8DC3CA171'
    'mesh_fade_fs.dxil' = 'E1536DA148D478259E3CD0962096FE2478C2EC74E8F960CDC69CE8325021CC7C'
    'mesh_fs.dxil' = 'E2FEB319C824C50EE6CEEECF80A8505C81FB3EB731E5DC47D2AF48F6F26B683E'
    'mesh_paint_fade_fs.dxil' = '48FFB37BD7636A75D0620AC9D7DA10CBAF228C862B2A3C87E41789135C2514D4'
    'mesh_paint_fs.dxil' = '58AE58E3289D006FBAE6F310D9F819FB1032968BA35210765884DC3457E149F1'
    'outline_fs.dxil' = 'F1D9CC4B4662DDB4AADA26309EDB6E844D1685D9B49DB02CD42961E0189D0F93'
    'part_fade_fs.dxil' = '309E73C7520E176667DAB493332CFBE4FBC066F4DF6F1CFBE75C552954F3AF9E'
    'part_fs.dxil' = '82F466D31C0DD5AC20A0C3FD5B0D3CF4847CB0F88295BEE493CB91A8B5EC38F7'
    'rock_fs.dxil' = '6FBAFD3D56F8C4E1EB3A19948499F6C25A51B59FBF5A2BC2B1C9CC3E48E36264'
    'sheet_fs.dxil' = '10FD94F69718F3008ABCF22D5CCAEB4DF4B3FBB0A8EEBEE087EEF5F51378BFBA'
    'skin_tex_fade_fs.dxil' = '23374062E3DFD629C3A252A06CDFF5F4AB49E0190EFF6171C53C296E09319FBD'
    'skin_tex_fs.dxil' = 'E1A1564A91CDCD083DD6929E74DD6F99512E4A2F2B84477CAF6E63A00391EE9A'
    'sky_fs.dxil' = 'F97E0AEABE6D4496ECF040F7B365D3195B3605E42B5E3F7729C0C4032B877802'
    'terrain_culvert_fs.dxil' = '0B0AEE2BF12DFAB3D4ED92D79AD968F167F0DE98D74F3ED94A1208AAE9B3680B'
    'terrain_fs.dxil' = 'D33E2B39903B57D61EA389E362497605669FB830219D4E30725AFCD532F1EBC8'
    'terrain_fs_sheet.dxil' = 'E2DB6773894889B8BAFFC501531C5618C120419ACB3971CBD5EEE847279897EF'
    'tree_fade_fs.dxil' = '08790FE2CC9B30B78D4B9AD36E676CAF93B15D08C9610F4552ADCA4135AC0139'
    'tree_fs.dxil' = '6C8238C185F1407A61B6081F635CB080A58AEC8DDFAEC5CC3BDABC7C476B1EA7'
    'water_fs.dxil' = '892369DA178C9C11AF218227D6FB4A42C635565E1195468A0035E259981B97C0'
    'water_patch_culvert_fs.dxil' = '5B79B01880140EAF2D0E1379C054369865EF04D40F01E95937BB291E2B00411C'
    'water_patch_fs.dxil' = '1BFE9BA2DAF0D4F4020227ED066F047C23017EAD7A856E4149CF730DFC4C0C40'
}
# Staging 5 has its own version of these two.
$OwnStaging = @{
    'grain_vs.dxil' = 'E9865F26E1F560E3B1968A27AE548EA43FCF4A21B603F05A82C3CCB5AC24E7C5'
    'clump_vs.dxil' = '967EA96EFD5AF394FAF94E43C7DE3737D45F917C58368B028F111F25686B47B2'
}
$Staging = $false

# The parts you can switch. Files that work as a pair stay together.
$Files = @{
    Ground   = @('terrain_fs.dxil', 'terrain_fs_sheet.dxil', 'terrain_culvert_fs.dxil', 'sheet_fs.dxil')
    Rocks    = @('rock_fs.dxil')
    Dirt     = @('grain_fs.dxil', 'grain_vs.dxil', 'clump_vs.dxil', 'clod_fs.dxil')
    Grass    = @('grass_fs.dxil', 'grass_vs.dxil', 'grass_tuft_fs.dxil')
    Trees    = @('tree_fs.dxil', 'tree_fade_fs.dxil')
    Machines = @('mesh_fs.dxil', 'mesh_fade_fs.dxil', 'mesh_paint_fs.dxil', 'mesh_paint_fade_fs.dxil', 'part_fs.dxil', 'part_fade_fs.dxil')
    People   = @('skin_tex_fs.dxil', 'skin_tex_fade_fs.dxil')
    Water    = @('water_fs.dxil', 'water_patch_fs.dxil', 'water_patch_culvert_fs.dxil')
}
$Parts = @('Ground', 'Rocks', 'Dirt', 'Grass', 'Trees', 'Machines', 'People', 'Water')
$PartName = @{ Ground = 'Ground'; Rocks = 'Rocks'; Dirt = 'Loose dirt'; Grass = 'Grass'; Trees = 'Trees'; Machines = 'Machines'; People = 'People'; Water = 'Water' }

# The values you can change.
$Values = @('Light', 'Clouds', 'Dof', 'Blur', 'Sharp', 'Bright', 'Colour')
$ValueName = @{ Light = 'Light quality'; Clouds = 'Cloud quality'; Dof = 'Depth of field'; Blur = 'Motion blur'; Sharp = 'Sharpness'; Bright = 'Brightness'; Colour = 'Colour' }
$Choices = @{
    Light  = @('Off', 'Low', 'Medium', 'High', 'Ultra')
    Clouds = @('Off', 'Low', 'Medium', 'High')
    Dof    = @('Off') + @(1..10 | ForEach-Object { "$($_ * 10)" })
    Blur   = @('Off') + @(1..10 | ForEach-Object { "$($_ * 10)" })
    Sharp  = @('Off', '25', '50', '75', '100')
    Bright = @(0..8 | ForEach-Object { "$(80 + $_ * 5)" })
    Colour = @(0..8 | ForEach-Object { "$(60 + $_ * 10)" })
}
# These need the light step, so they do nothing while Light quality is Off.
$NeedsLight = @('Dof', 'Blur', 'Dirt', 'Water')

# The levels. Brightness and Colour stay how you set them, except on Off.
$LevelNames = @('Ultra', 'High', 'Medium', 'Low', 'Off')
$Levels = @{
    Ultra  = @{ Light = 'Ultra';  Clouds = 'High';   Dof = '50';  Blur = '100'; Sharp = '50'; Parts = $Parts }
    High   = @{ Light = 'High';   Clouds = 'High';   Dof = 'Off'; Blur = 'Off'; Sharp = '50'; Parts = $Parts }
    Medium = @{ Light = 'Medium'; Clouds = 'Medium'; Dof = 'Off'; Blur = 'Off'; Sharp = '50'; Parts = $Parts }
    Low    = @{ Light = 'Low';    Clouds = 'Low';    Dof = 'Off'; Blur = 'Off'; Sharp = '50'; Parts = @('Water') }
    Off    = @{ Light = 'Off';    Clouds = 'Off';    Dof = 'Off'; Blur = 'Off'; Sharp = 'Off'; Parts = @() }
}
$About = @{
    Ultra  = 'Everything on, best quality'
    High   = 'Everything on, no blur, a bit lighter to run'
    Medium = 'Everything on, much less work for the graphics card'
    Low    = 'For slow PCs: light, water and clouds at their lowest'
    Off    = 'The normal game'
    Custom = 'Your own mix'
}

function Get-Print($path) {
    if (Test-Path -LiteralPath $path) { return (Get-FileHash -LiteralPath $path -Algorithm SHA256 -ErrorAction Stop).Hash }
    return ''
}

# Works out which file each game shader should be, for these settings.
function Get-Plan($set) {
    $plan = @{}
    $lit = $set.Light -ne 'Off'
    foreach ($p in $Parts) {
        $from = 'backup'
        if ($set[$p] -eq 'On' -and ($lit -or $NeedsLight -notcontains $p)) { $from = 'on' }
        foreach ($name in $Files[$p]) {
            $plan[$name] = "$from\$name"
            if ($from -eq 'on' -and $Staging -and $OwnStaging.ContainsKey($name)) { $plan[$name] = "staging5\$name" }
        }
    }
    $plan['outline_fs.dxil'] = 'backup\outline_fs.dxil'
    if ($lit) {
        $dof = $set.Dof; if ($dof -eq 'Off') { $dof = '0' }
        $plan['outline_fs.dxil'] = "light\$($set.Light)_$dof.dxil"
    }
    $plan['sky_fs.dxil'] = 'backup\sky_fs.dxil'
    if ($set.Clouds -ne 'Off') { $plan['sky_fs.dxil'] = "clouds\$($set.Clouds).dxil" }
    $plan['composite_fs.dxil'] = 'backup\composite_fs.dxil'
    $plan['bloom_down_fs.dxil'] = 'backup\bloom_down_fs.dxil'
    if ($lit -and $set.Blur -ne 'Off') {
        $plan['composite_fs.dxil'] = "blur\$($set.Blur).dxil"
        $plan['bloom_down_fs.dxil'] = 'blur\bloom_down_fs.dxil'
    }
    $sharp = $set.Sharp; if ($sharp -eq 'Off') { $sharp = '0' }
    $picture = "$($sharp)_$($set.Bright)_$($set.Colour)"
    $plan['fxaa_fs.dxil'] = 'backup\fxaa_fs.dxil'
    if ($picture -ne '0_100_100') { $plan['fxaa_fs.dxil'] = "picture\$picture.dxil" }
    return $plan
}

# Copies only the files that need to change, and checks each one got there.
function Set-Game($set) {
    $plan = Get-Plan $set
    $count = 0
    foreach ($name in $plan.Keys) {
        $source = Join-Path $Here $plan[$name]
        $target = Join-Path $Shaders $name
        $want = Get-Print $source
        if (-not $want) { throw "Missing $($plan[$name])" }
        if ((Get-Print $target) -ne $want) {
            Copy-Item -LiteralPath $source -Destination $target -Force -ErrorAction Stop
            if ((Get-Print $target) -ne $want) { throw "Could not copy $name" }
            $count++
        }
    }
    return $count
}

# Your settings are kept in "my settings.txt" in this folder.
$SaveFile = Join-Path $Here 'my settings.txt'
function Save-Settings {
    Set-Content -LiteralPath $SaveFile -Encoding ASCII -ErrorAction Stop -Value (@(($Values + $Parts) | ForEach-Object { "$_=$($Now[$_])" }) + "show=$([bool]$ui.AutoShow.IsChecked)")
}
function Read-Settings {
    $set = @{}
    if (Test-Path -LiteralPath $SaveFile) {
        foreach ($line in @(Get-Content -LiteralPath $SaveFile)) {
            $bit = $line.Split('=')
            if ($bit.Count -ne 2) { continue }
            $k = $bit[0].Trim(); $v = $bit[1].Trim()
            if ($Values -contains $k -and $Choices[$k] -contains $v) { $set[$k] = $v }
            if ($Parts -contains $k -and @('On', 'Off') -contains $v) { $set[$k] = $v }
        }
    }
    if ($set.Count -eq $Values.Count + $Parts.Count) { return $set }
    return $null
}

# Reads what is in the game right now. Used the first time, before
# anything is saved.
function Read-Game($ours) {
    $set = @{ Light = 'Off'; Clouds = 'Off'; Dof = 'Off'; Blur = 'Off'; Sharp = 'Off'; Bright = '100'; Colour = '100' }
    $is = { param($name) $ours[(Get-Print (Join-Path $Shaders $name))] }
    $f = & $is 'outline_fs.dxil'
    if ($f -match '^light\\(\w+)_(\d+)') { $set.Light = $Matches[1]; if ($Matches[2] -ne '0') { $set.Dof = $Matches[2] } }
    $f = & $is 'sky_fs.dxil';       if ($f -match '^clouds\\(\w+)') { $set.Clouds = $Matches[1] }
    $f = & $is 'composite_fs.dxil'; if ($f -match '^blur\\(\d+)') { $set.Blur = $Matches[1] }
    $f = & $is 'fxaa_fs.dxil'
    if ($f -match '^picture\\(\d+)_(\d+)_(\d+)\.') { $set.Bright = $Matches[2]; $set.Colour = $Matches[3]; if ($Matches[1] -ne '0') { $set.Sharp = $Matches[1] } }
    foreach ($p in $Parts) {
        $set[$p] = 'Off'
        if ((& $is $Files[$p][0]) -match '^(on|staging5)\\') { $set[$p] = 'On' }
    }
    return $set
}

# Checks the game version, then backs up every file that is still the
# game's own. Gives back a message if something is wrong.
function Start-Check($ours) {
    if (-not (Test-Path -LiteralPath (Join-Path $Game 'dirttown.exe'))) {
        return 'Put this whole folder inside your Dirt Town folder, next to dirttown.exe.'
    }
    # Normal game or staging 5? One file that differs between them tells.
    $test = Get-Print (Join-Path $Shaders 'clump_vs.dxil')
    if ($test -eq $OwnStaging['clump_vs.dxil'] -or $ours[$test] -like 'staging5\*') {
        $script:Staging = $true
        foreach ($name in $OwnStaging.Keys) { $Own[$name] = $OwnStaging[$name] }
        $ui.Sub.Text = 'Dirt Town staging 5'
    }
    $print = @{}
    foreach ($name in $Own.Keys) {
        $print[$name] = Get-Print (Join-Path $Shaders $name)
        if ($print[$name] -ne $Own[$name] -and -not $ours.ContainsKey($print[$name])) { return 'Your Dirt Town is a different version to the one this was made for. Nothing was changed.' }
    }
    $backup = Join-Path $Here 'backup'
    if (-not (Test-Path -LiteralPath $backup)) { [void](New-Item -ItemType Directory -Path $backup -ErrorAction Stop) }
    foreach ($name in $Own.Keys) {
        $keep = Join-Path $backup $name
        if ((Get-Print $keep) -eq $Own[$name]) { continue }
        # An older Cherry Graphics folder may have the original.
        $old = Join-Path (Join-Path $Game 'Cherry Graphics Staging 5\backup') $name
        if ($print[$name] -ne $Own[$name] -and (Get-Print $old) -eq $Own[$name]) {
            Copy-Item -LiteralPath $old -Destination $keep -Force -ErrorAction Stop
            continue
        }
        if ($print[$name] -ne $Own[$name]) { return 'Some of the game''s original files are missing. In Steam, use Verify integrity of game files, then open this again.' }
        Copy-Item -LiteralPath (Join-Path $Shaders $name) -Destination $keep -Force -ErrorAction Stop
    }
    # Graphics OFF.bat reads this to be sure the backup fits the game.
    Set-Content -LiteralPath (Join-Path $backup 'game size.txt') -Encoding ASCII -ErrorAction Stop -Value (Get-Item -LiteralPath (Join-Path $Game 'dirttown.exe')).Length
    return ''
}

# ---------------------------- How it looks ----------------------------
[xml]$xaml = @'
<Window Focusable="True" xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="Cherry Graphics" Width="440" Height="900" Left="0" Top="0" WindowStyle="None" ResizeMode="NoResize"
        AllowsTransparency="True" Background="Transparent" Topmost="True" ShowInTaskbar="False"
        WindowStartupLocation="Manual" FontFamily="Segoe UI" TextOptions.TextFormattingMode="Display">
  <Window.Resources>
    <Style x:Key="Level" TargetType="RadioButton">
      <Setter Property="Foreground" Value="#A8FFFFFF"/><Setter Property="FontSize" Value="15"/><Setter Property="Cursor" Value="Hand"/>
      <Setter Property="FocusVisualStyle" Value="{x:Null}"/><Setter Property="Margin" Value="0,0,16,0"/>
      <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="RadioButton">
        <Border x:Name="Line" Background="Transparent" BorderBrush="Transparent" BorderThickness="0,0,0,2" Padding="0,4,0,6"><ContentPresenter/></Border>
        <ControlTemplate.Triggers>
          <Trigger Property="IsMouseOver" Value="True"><Setter Property="Foreground" Value="White"/></Trigger>
          <Trigger Property="IsChecked" Value="True"><Setter Property="Foreground" Value="White"/><Setter TargetName="Line" Property="BorderBrush" Value="White"/></Trigger>
        </ControlTemplate.Triggers>
      </ControlTemplate></Setter.Value></Setter>
    </Style>
    <Style x:Key="Fill" TargetType="RepeatButton">
      <Setter Property="Focusable" Value="False"/>
      <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="RepeatButton">
        <Border Background="Transparent"><Border Height="2" Background="White" Margin="0,0,-5,0"/></Border>
      </ControlTemplate></Setter.Value></Setter>
    </Style>
    <Style x:Key="Rest" TargetType="RepeatButton">
      <Setter Property="Focusable" Value="False"/>
      <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="RepeatButton">
        <Border Background="Transparent"><Border Height="2" Background="#50FFFFFF" Margin="-5,0,0,0"/></Border>
      </ControlTemplate></Setter.Value></Setter>
    </Style>
    <Style x:Key="Slide" TargetType="Slider">
      <Setter Property="Cursor" Value="Hand"/><Setter Property="FocusVisualStyle" Value="{x:Null}"/>
      <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="Slider">
        <Grid x:Name="Whole" Background="Transparent" Height="30">
          <Track x:Name="PART_Track">
            <Track.DecreaseRepeatButton><RepeatButton Command="Slider.DecreaseLarge" Style="{StaticResource Fill}"/></Track.DecreaseRepeatButton>
            <Track.IncreaseRepeatButton><RepeatButton Command="Slider.IncreaseLarge" Style="{StaticResource Rest}"/></Track.IncreaseRepeatButton>
            <Track.Thumb><Thumb><Thumb.Template><ControlTemplate TargetType="Thumb"><Grid Background="Transparent" Width="18" Height="28"><Ellipse Width="14" Height="14" Fill="White"/></Grid></ControlTemplate></Thumb.Template></Thumb></Track.Thumb>
          </Track>
        </Grid>
        <ControlTemplate.Triggers><Trigger Property="IsEnabled" Value="False"><Setter TargetName="Whole" Property="Opacity" Value="0.35"/></Trigger></ControlTemplate.Triggers>
      </ControlTemplate></Setter.Value></Setter>
    </Style>
    <Style x:Key="Switch" TargetType="CheckBox">
      <Setter Property="Foreground" Value="#80FFFFFF"/><Setter Property="FontSize" Value="15"/><Setter Property="Cursor" Value="Hand"/>
      <Setter Property="FocusVisualStyle" Value="{x:Null}"/>
      <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="CheckBox">
        <Grid x:Name="Row" Background="Transparent" Height="32">
          <ContentPresenter VerticalAlignment="Center"/>
          <Ellipse x:Name="Dot" Width="11" Height="11" Stroke="#A0FFFFFF" StrokeThickness="1.5" Fill="Transparent" HorizontalAlignment="Right" VerticalAlignment="Center" Margin="0,0,2,0"/>
        </Grid>
        <ControlTemplate.Triggers>
          <Trigger Property="IsChecked" Value="True"><Setter Property="Foreground" Value="White"/><Setter TargetName="Dot" Property="Fill" Value="White"/><Setter TargetName="Dot" Property="Stroke" Value="White"/></Trigger>
          <Trigger Property="IsMouseOver" Value="True"><Setter Property="Foreground" Value="White"/></Trigger>
          <Trigger Property="IsEnabled" Value="False"><Setter TargetName="Row" Property="Opacity" Value="0.35"/></Trigger>
        </ControlTemplate.Triggers>
      </ControlTemplate></Setter.Value></Setter>
    </Style>
    <Style x:Key="Big" TargetType="Button">
      <Setter Property="Foreground" Value="Black"/><Setter Property="FontSize" Value="15"/><Setter Property="FontWeight" Value="SemiBold"/><Setter Property="Cursor" Value="Hand"/>
      <Setter Property="FocusVisualStyle" Value="{x:Null}"/>
      <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="Button">
        <Border x:Name="Box" Background="White" CornerRadius="4" Padding="0,10"><ContentPresenter HorizontalAlignment="Center"/></Border>
        <ControlTemplate.Triggers><Trigger Property="IsMouseOver" Value="True"><Setter TargetName="Box" Property="Background" Value="#D8D8D8"/></Trigger></ControlTemplate.Triggers>
      </ControlTemplate></Setter.Value></Setter>
    </Style>
    <Style x:Key="Plain" TargetType="Button">
      <Setter Property="Foreground" Value="#A8FFFFFF"/><Setter Property="FontSize" Value="14"/><Setter Property="Cursor" Value="Hand"/>
      <Setter Property="FocusVisualStyle" Value="{x:Null}"/>
      <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="Button">
        <Border Background="Transparent" Padding="0,6"><ContentPresenter/></Border>
        <ControlTemplate.Triggers><Trigger Property="IsMouseOver" Value="True"><Setter Property="Foreground" Value="White"/></Trigger></ControlTemplate.Triggers>
      </ControlTemplate></Setter.Value></Setter>
    </Style>
  </Window.Resources>
  <Grid>
    <Grid.Background>
      <LinearGradientBrush StartPoint="0,0" EndPoint="1,0">
        <GradientStop Color="#EE000000" Offset="0"/><GradientStop Color="#D8000000" Offset="0.86"/><GradientStop Color="#00000000" Offset="1"/>
      </LinearGradientBrush>
    </Grid.Background>
    <DockPanel Margin="32,28,60,20">
      <Grid x:Name="Bar" DockPanel.Dock="Top" Margin="0,0,0,18">
        <StackPanel>
          <TextBlock Text="Cherry Graphics" Foreground="White" FontSize="28" FontWeight="Light"/>
          <TextBlock x:Name="Sub" Text="Dirt Town" Foreground="#90FFFFFF" FontSize="13" Margin="1,2,0,0"/>
        </StackPanel>
        <Button x:Name="Hide" Style="{StaticResource Plain}" Content="Hide" HorizontalAlignment="Right" VerticalAlignment="Top"/>
      </Grid>
      <StackPanel DockPanel.Dock="Bottom">
        <TextBlock x:Name="Note" Foreground="White" FontSize="14" TextWrapping="Wrap" Margin="0,10,0,8"/>
        <Button x:Name="Restart" Style="{StaticResource Big}" Content="Restart game to see it" Visibility="Collapsed" Margin="0,2,0,8"/>
        <CheckBox x:Name="AutoShow" Style="{StaticResource Switch}" Content="Show this when the game starts" FontSize="13"/>
        <Grid>
          <TextBlock x:Name="KeyText" Foreground="#90FFFFFF" FontSize="13" VerticalAlignment="Center"/>
          <Button x:Name="Quit" Style="{StaticResource Plain}" Content="Quit" HorizontalAlignment="Right"/>
        </Grid>
      </StackPanel>
      <ScrollViewer VerticalScrollBarVisibility="Hidden" Focusable="False">
        <StackPanel x:Name="Body">
          <StackPanel x:Name="LevelRow" Orientation="Horizontal"/>
          <TextBlock x:Name="LevelText" Foreground="#90FFFFFF" FontSize="13" Margin="0,8,0,12" TextWrapping="Wrap"/>
          <StackPanel x:Name="ValueList"/>
          <Border Height="1" Background="#38FFFFFF" Margin="0,12,0,8"/>
          <StackPanel x:Name="PartList"/>
        </StackPanel>
      </ScrollViewer>
    </DockPanel>
  </Grid>
</Window>
'@
$window = [System.Windows.Markup.XamlReader]::Load((New-Object System.Xml.XmlNodeReader $xaml))
$ui = @{}
foreach ($n in 'Bar', 'Sub', 'Hide', 'Body', 'LevelRow', 'LevelText', 'ValueList', 'PartList', 'Note', 'KeyText', 'Quit', 'AutoShow', 'Restart') { $ui[$n] = $window.FindName($n) }
$ui.KeyText.Text = "$KeyName shows and hides this"

$Now = @{}
$script:seen = $false      # the game has been seen running
$levelButton = @{}
$slider = @{}
$valueText = @{}
$busy = $false      # true while the panel moves the sliders itself
$partSwitch = @{}

function Test-Level($level) {
    $l = $Levels[$level]
    foreach ($v in 'Light', 'Clouds', 'Dof', 'Blur', 'Sharp') { if ($Now[$v] -ne $l[$v]) { return $false } }
    foreach ($p in $Parts) { if (($Now[$p] -eq 'On') -ne ($l.Parts -contains $p)) { return $false } }
    return $true
}

function Get-Words($v, $c) {
    if ($c -match '^\d') { return "$c%" }
    return $c
}

function Update-Panel {
    $script:busy = $true
    $lit = $Now.Light -ne 'Off'
    foreach ($v in $Values) {
        $slider[$v].Value = [array]::IndexOf($Choices[$v], $Now[$v])
        $slider[$v].IsEnabled = ($lit -or $NeedsLight -notcontains $v)
        $valueText[$v].Text = Get-Words $v $Now[$v]
    }
    $script:busy = $false
    foreach ($p in $Parts) {
        $partSwitch[$p].IsChecked = ($Now[$p] -eq 'On')
        $partSwitch[$p].IsEnabled = ($lit -or $NeedsLight -notcontains $p)
    }
    $level = 'Custom'
    foreach ($l in $LevelNames) { if (Test-Level $l) { $level = $l } }
    foreach ($l in $LevelNames) { $levelButton[$l].IsChecked = ($l -eq $level) }
    $ui.LevelText.Text = $About[$level]
}

# Live update (optional extra). When its helper is loaded in the game, this
# writes the list of files to use to "live.txt" and the helper swaps them in.
$script:liveId = ''
$script:liveTill = [DateTime]::MinValue
$script:liveWords = ''
function Test-Live {
    $m = $null
    try { if ([System.Threading.Mutex]::TryOpenExisting('CherryGraphicsLive', [ref]$m)) { $m.Dispose(); return $true } } catch { }
    return $false
}
function Send-Live($set) {
    $script:liveId = [DateTime]::Now.Ticks.ToString()
    $plan = Get-Plan $set
    $lines = @("id=$($script:liveId)") + @($plan.Keys | ForEach-Object { "$_=$($plan[$_])" }) + 'end'
    $new = Join-Path $Here 'live.new'
    [System.IO.File]::WriteAllLines($new, [string[]]$lines)
    Move-Item -LiteralPath $new -Destination (Join-Path $Here 'live.txt') -Force -ErrorAction Stop
}
$liveTimer = New-Object System.Windows.Threading.DispatcherTimer
$liveTimer.Interval = [TimeSpan]::FromMilliseconds(150)
$liveTimer.Add_Tick({
    $done = ''
    try { $done = [System.IO.File]::ReadAllText((Join-Path $Here 'live done.txt')) } catch { }
    if ($done -eq "$($script:liveId) ok") { $liveTimer.Stop(); $ui.Note.Text = "$($script:liveWords) On now." }
    elseif ($done -eq "$($script:liveId) failed" -or [DateTime]::Now -gt $script:liveTill) {
        $liveTimer.Stop(); Write-Log 'live change failed'
        $ui.Note.Text = "$($script:liveWords) Saved, but it needs a restart to show."; $ui.Restart.Visibility = 'Visible'
    }
})

# Changes some settings, puts them in the game and saves them.
function Set-Now($change, $words) {
    $old = $Now.Clone()
    foreach ($k in $change.Keys) { $Now[$k] = $change[$k] }
    try {
        $live = Test-Live
        if ($live) { Send-Live $Now }
        [void](Set-Game $Now)
        Save-Settings
        if ($live) {
            $ui.Note.Text = "$words Changing..."
            $script:liveWords = $words; $script:liveTill = [DateTime]::Now.AddSeconds(90); $liveTimer.Start()
        } else {
            $ui.Note.Text = "$words Saved."
            if ($script:seen) { $ui.Restart.Visibility = 'Visible' }
        }
    } catch {
        foreach ($k in $old.Keys) { $Now[$k] = $old[$k] }
        try { [void](Set-Game $Now) } catch { }
        $ui.Note.Text = 'Could not change the files. Close the game and try again.'
    }
    Update-Panel
}

foreach ($l in 'Off', 'Low', 'Medium', 'High', 'Ultra') {
    $b = New-Object System.Windows.Controls.RadioButton
    $b.Content = $l; $b.Tag = $l; $b.Style = $window.FindResource('Level')
    $b.Add_Click({
        $timer.Stop(); $waiting.Clear()
        $level = $this.Tag; $change = @{}
        foreach ($v in 'Light', 'Clouds', 'Dof', 'Blur', 'Sharp') { $change[$v] = $Levels[$level][$v] }
        foreach ($p in $Parts) { $change[$p] = 'Off'; if ($Levels[$level].Parts -contains $p) { $change[$p] = 'On' } }
        if ($level -eq 'Off') { $change.Bright = '100'; $change.Colour = '100' }
        Set-Now $change "Set to $level."
    })
    $levelButton[$l] = $b
    [void]$ui.LevelRow.Children.Add($b)
}
# A slider is put in the game a moment after you stop moving it.
$waiting = @{}
$timer = New-Object System.Windows.Threading.DispatcherTimer
$timer.Interval = [TimeSpan]::FromMilliseconds(450)
function Send-Waiting {
    $timer.Stop()
    if ($waiting.Count -eq 0) { return }
    $change = $waiting.Clone(); $waiting.Clear()
    $words = @($change.Keys | ForEach-Object { "$($ValueName[$_]): $(Get-Words $_ $change[$_])." }) -join ' '
    Set-Now $change $words
}
$timer.Add_Tick({ if ([System.Windows.Input.Mouse]::LeftButton -ne 'Pressed') { Send-Waiting } })

foreach ($v in $Values) {
    $row = New-Object System.Windows.Controls.Grid
    $row.Height = 38
    $label = New-Object System.Windows.Controls.TextBlock
    $label.Text = $ValueName[$v]; $label.Foreground = 'White'; $label.FontSize = 15
    $label.VerticalAlignment = 'Center'; $label.Margin = '0'
    $bar = New-Object System.Windows.Controls.Slider
    $bar.Style = $window.FindResource('Slide'); $bar.Tag = $v
    $bar.Width = 164; $bar.HorizontalAlignment = 'Right'; $bar.VerticalAlignment = 'Center'; $bar.Margin = '0,0,66,0'
    $bar.Minimum = 0; $bar.Maximum = $Choices[$v].Count - 1
    $bar.TickFrequency = 1; $bar.IsSnapToTickEnabled = $true; $bar.IsMoveToPointEnabled = $true
    $bar.SmallChange = 1; $bar.LargeChange = 1
    $text = New-Object System.Windows.Controls.TextBlock
    $text.Foreground = '#C0FFFFFF'; $text.FontSize = 13; $text.HorizontalAlignment = 'Right'; $text.VerticalAlignment = 'Center'; $text.Margin = '0'
    $slider[$v] = $bar; $valueText[$v] = $text
    $bar.Add_ValueChanged({
        if ($script:busy) { return }
        $k = $this.Tag; $c = $Choices[$k][[int]$this.Value]
        $valueText[$k].Text = Get-Words $k $c
        $waiting[$k] = $c
        $timer.Stop(); $timer.Start()
        # Live: show it while the slider is still moving.
        if (Test-Live) {
            $try = $Now.Clone(); foreach ($w in $waiting.Keys) { $try[$w] = $waiting[$w] }
            try { Send-Live $try } catch { }
        }
    })
    [void]$row.Children.Add($label); [void]$row.Children.Add($bar); [void]$row.Children.Add($text)
    [void]$ui.ValueList.Children.Add($row)
}
foreach ($p in $Parts) {
    $c = New-Object System.Windows.Controls.CheckBox
    $c.Content = $PartName[$p]; $c.Tag = $p; $c.Style = $window.FindResource('Switch')
    $c.Add_Click({
        $k = $this.Tag; $to = 'Off'; if ($this.IsChecked) { $to = 'On' }
        Set-Now @{ $k = $to } "$($PartName[$k]) $($to.ToLower())."
    })
    $partSwitch[$p] = $c
    [void]$ui.PartList.Children.Add($c)
}

# ------------------------- Showing and hiding -------------------------
$script:before = [IntPtr]::Zero
function Show-Panel {
    Write-Log 'shown'
    $script:before = [Cherry.Win]::GetForegroundWindow()
    $window.Show()
    [void]$window.Activate()
    [void]$window.Focus()
}
function Hide-Panel {
    $window.Hide()
    if ($script:before -ne [IntPtr]::Zero) { [void][Cherry.Win]::SetForegroundWindow($script:before) }
}
$ui.Hide.Add_Click({ Hide-Panel })
# Asks the game to close, the same as clicking its X, then starts it again.
$script:again = $false
$script:sure = $false
$ui.Restart.Add_Click({
    if (-not $script:sure) {
        $script:sure = $true
        $ui.Restart.Content = 'Saved your game? Click again'
        return
    }
    Send-Waiting
    $script:again = $true
    $ui.Restart.Content = 'Waiting for the game to close...'
    foreach ($g in @(Get-Process -Name dirttown -ErrorAction SilentlyContinue)) { [void]$g.CloseMainWindow() }
})
$ui.Quit.Add_Click({ Send-Waiting; $window.Close() })
$window.Height = [System.Windows.SystemParameters]::PrimaryScreenHeight
$window.Add_PreviewKeyDown({ if ($_.Key -eq 'Escape') { Hide-Panel } })

$helper = New-Object System.Windows.Interop.WindowInteropHelper $window
$handle = $helper.EnsureHandle()
$hook = [System.Windows.Interop.HwndSourceHook]{
    param($hwnd, $msg, $wParam, $lParam, $handled)
    if ($msg -eq 0x0312) { if ($window.IsVisible) { Hide-Panel } else { Show-Panel } }
    return [IntPtr]::Zero
}
[System.Windows.Interop.HwndSource]::FromHwnd($handle).AddHook($hook)
$gotKey = [Cherry.Win]::RegisterHotKey($handle, 1, 0x4002, $KeyCode)

$ui.AutoShow.IsChecked = -not ((Test-Path -LiteralPath $SaveFile) -and (@(Get-Content -LiteralPath $SaveFile) -contains 'show=False'))
$ui.AutoShow.Add_Click({ try { Save-Settings } catch { $ui.Note.Text = 'Could not save that.' } })

# Fingerprints of every file that came with this.
$ours = @{}
$restored = $false
$fresh = $false
try {
    foreach ($d in 'on', 'staging5', 'light', 'clouds', 'blur', 'picture') {
        foreach ($f in Get-ChildItem -LiteralPath (Join-Path $Here $d) -Filter *.dxil -ErrorAction Stop) { $ours[(Get-Print $f.FullName)] = "$d\$($f.Name)" }
    }
    $problem = Start-Check $ours
} catch { $problem = 'Could not read or back up the files. Close the game, unzip the whole folder again and retry.' }
if (-not $problem) {
    try {
        $saved = Read-Settings
        $first = Read-Game $ours
        if ($saved) { $first = $saved }
        elseif ($first.Light -eq 'Off' -and $first.Clouds -eq 'Off' -and $first.Sharp -eq 'Off' -and -not ($Parts | Where-Object { $first[$_] -eq 'On' })) {
            # Never used before: start on High.
            foreach ($v in 'Light', 'Clouds', 'Dof', 'Blur', 'Sharp') { $first[$v] = $Levels.High[$v] }
            foreach ($p in $Parts) { $first[$p] = 'On' }
            $fresh = $true
        }
        foreach ($k in $first.Keys) { $Now[$k] = $first[$k] }
        $restored = (Set-Game $Now) -gt 0
        Save-Settings
    } catch { $problem = 'Could not put your settings on. Close the game and try again.' }
}
if ($problem) { $ui.Body.Visibility = 'Collapsed'; $ui.Note.Text = $problem }
else { Update-Panel; $ui.Note.Text = 'Game slow? Go down a level, or turn Light quality down first.' }
if ($restored) { $ui.Note.Text = 'Your saved settings are back on. If the game is open, restart it.' }
if ($fresh -and -not $problem) { $ui.Note.Text = 'High is on. Game slow? Click Medium or Low.' }
if (-not $gotKey) { $ui.KeyText.Text = "$KeyName is used by another program" ; $ui.Hide.Visibility = 'Collapsed' }

Write-Log "ready, key: $gotKey, problem: $problem"

$app = New-Object System.Windows.Application
$app.ShutdownMode = 'OnExplicitShutdown'
$window.Add_Closed({ [void][Cherry.Win]::UnregisterHotKey($handle, 1); $app.Shutdown() })
# Tells "Steam Start.bat" the files are ready, so it can start the game.
try { Set-Content -LiteralPath (Join-Path $Here 'ready.txt') -Encoding ASCII -Value 'ready' } catch { }

# Opens with the game and closes with it.
$script:shown = -not $WithGame -or [bool]$problem
$script:ticks = 0
$watch = New-Object System.Windows.Threading.DispatcherTimer
$watch.Interval = [TimeSpan]::FromSeconds(1)
$watch.Add_Tick({
    $script:ticks++
    $running = @(Get-Process -Name dirttown -ErrorAction SilentlyContinue)
    if ($running.Count -gt 0) {
        if (-not $script:seen) { Write-Log 'game found' }
        $script:seen = $true
        if (-not $script:shown -and $running[0].MainWindowHandle -ne [IntPtr]::Zero) {
            $script:shown = $true
            if ($ui.AutoShow.IsChecked) { Show-Panel }
        }
    } elseif ($script:seen -and $script:again) {
        $script:seen = $false; $script:again = $false; $script:sure = $false; $script:shown = $false; $script:ticks = 0
        $ui.Restart.Visibility = 'Collapsed'; $ui.Restart.Content = 'Restart game to see it'
        $window.Hide(); Start-Game
    } elseif ($script:seen -or ($WithGame -and -not $script:shown -and $script:ticks -gt 180)) {
        Write-Log 'game closed'; $watch.Stop(); Send-Waiting; $window.Close()
    }
})
$watch.Start()
if ($script:shown) { Show-Panel }
if ($Play -and -not $problem -and @(Get-Process -Name dirttown -ErrorAction SilentlyContinue).Count -eq 0) { Start-Game }
[void]$app.Run()
$mutex.ReleaseMutex()
