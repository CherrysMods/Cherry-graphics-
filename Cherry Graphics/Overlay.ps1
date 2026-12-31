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
# Files from older Cherry Graphics versions, so an update knows them.
$OldOurs = @(
    '6CDA92BE2C2804D41737124A44CD0907DA88C0533A605BEA48AB2DAF6D44BB98',
    'D237468D646E8A8625BFB9798E6A44026DE9DEDEE47F35CCC364A6BFE0537DAA',
    'D2BFE2756EB1F643933793C8E6860EF7F470EBDC8C42A64487E465FA0EA1E20D',
    '3A22A9998D4FD389C6A011E393D7A0E169A7ED921D139D1DDF34A896BA5D9D02',
    'CA444DA318144820814515448767E87613E5CD80FB78BD417F548E6DD27EB885',
    '615CDD172D1263C05B260E8286AFACC78DC81A0679E76CDCCC2974FE53E93931',
    '6CFA46E515DF49EFFE825F5BCA170A3AB3FCC9418A0491E4CF30FDBF209F846C',
    'ABBF0D3102B2F73E40BD533ED0FE2ACCA3ACC2D6E72A1D35687BD00013F3B994',
    '34D6577701CC34C76FDCB3878303741BAC5EDA38047A95B81A77A1D883DCA7D5',
    'CA70FD7AABB59608291CC87E3B592D40205A34003A3ABB9037D3D076964363BA',
    '744A07B518FD7F7E1CBFBB7F601C94F3D727FCFCF9CFA24157E177D24B710C88',
    '615BBAF74E5DA9088D3E02E7A4AA6F46AE5EFFA7F5F3175D057A9FCBF29E61CD',
    '0151CAA42C703373FCD7AF15D74DF4188DFED7E466182C9ADF6344D4FCBBCFF7',
    '0169465D41B70C65792D550D2E103BE4DC6251D754B87AE8DBCBC851720E81F5',
    '01C066C315191CB25A80119208B06EB5B506F41404E5FF5728F9FC4B8F84E2B5',
    '032AD12B413EA1932954DFFEEFD569EA525DEEE893B1FCA0CDF40C1C502BBCB7',
    '04B8D6C1C58EE51104910CCE4073FACC399C7A83F1E0304C223D96EC1D4DE6F6',
    '04C32B8376E753356743DAF9CBDB7974712A09257FB6E372C1A76C0E7B4E88DD',
    '074376ECA5D725ABF18602CAA5C2EDED027A7D294F2FBA2A2085ADDBA4905B2B',
    '0A2A4D91560F99EAB28912CA628649BC82730671A84EEE277F18A7FCA67F5DDF',
    '0B472FBC841D013A40B2408D5AE5C67CD08F0190A761995F8DFBAF4ECF42FCBD',
    '0C56A5038F2DD8E748678DBC668336569EA79816B0CE0F74F07FACE565AD7547',
    '0CD22B0293689E83CD23AC1D72D41C0C62E0920F7FBAF3EE65B2A5300B62F268',
    '0D8CCCFF3902CE784CEA64AF3535B80D9F5A038FB487055B228BC545627039A9',
    '0F9A4F3E567E8BE48D88A350DDB16B1F9E03ACD64133D16FB742F3BE37750F7D',
    '0FBE4DE32A1BE431FD3338467BA75A4C2C141430591DAC873BDD354D05BCCD5D',
    '0FD149DE3741663C97D57C6F40E27C04CEE1FD639751ABC4533C995E1F2ABE60',
    '0FF0DCBFB07A362FEC3A08BB4D395D24085308E8B688C755D1974235236BEDFA',
    '108834D522F066B4DFD7886B2B26F972519A59D6EBEB0991C038A658CF081196',
    '115FF88CD05AEB6EDF082830B031F725FA6214653554ADD4E48BF27982D62BFF',
    '12F282E7AD7500A5AAA5C2B4BF6DDD32703DD9CC6302782EE72498B5690C5F3D',
    '14F50FB84576DF921ACAC46006B6FEFAE7B3A0F78BF5A1B2A66AF8D0629F217B',
    '165F82A494171F04D2ACF1D418F538362AC57EFAB56963F65EAC95158C25481C',
    '16DC10BF035C99E7FEF72A6D1E0AB71F23E4C37D5539F06C3092C33C52AFA1B5',
    '174790FE954222F429A6E5C7F3F3833EF15A366CD6B83E8E256E3FD5D17B86E3',
    '175354B8B03768418F8506A2745BCC06EE40375AED0A5073A9F562034581EB29',
    '188EAB658499EB85E19FC45743F3E008BF24F22AAFE35C9E7CB98DF4F12B7678',
    '19D86477576152E6B910F148F6F90C3ADBCA9AA3D2CD096743209D94B7DEF910',
    '1B3F92BE18E46DE9224EDBAB0E753A195407EAE45A488292E40378046E90A00A',
    '1B418B116E84AA2FE63C75CDF772B9BD0C2431EDDF5095F402A8DF30A4E3FD50',
    '1C71BCA36B8E0C0BBF8D598ED8B2DB7408315B3B1990466B7BE173F73649A7DC',
    '1C90BE5A82A9B6E61325961FB7F0062D6A6EB761BFBC374BD623E57BAFDAF508',
    '1D6E3724AB4D586A854E1BEB8ACDC4A77C085B5A87FC4C256E9B0A2562CF3D96',
    '1F2EF86F52B79436EF57A5750C57106A47ED20517CC3FE2DFE8CA017FAB4518E',
    '1F62F7034C30429ED5560B527920A034C2431994CFD4D70B742418319D70E0C8',
    '228D7EBBF79C0ADEA3B8B225716C11E086E8B7AB31802312C7CD4BFCB008B7F5',
    '235A432105FA80D1FDBACFF51D0F3873C6707E1BA1DFBAB2E5C0964F4E40A39B',
    '235C73DFCC441D72AF606CDF8BA8DEDC445B20E6BEE52A90B39C2EF1F28BDC56',
    '244A294C987DC22B248B2BD25C4C49392BAE98752FA0E868EDB959F80CDCB6D5',
    '25A2C578CA7EBFC3B73677CF403EFEE5459D68486FE6281459B0C0B6ED93E241',
    '25EF9687B05B78500DC03972C4684489E64AD4662E21F4DE36AE30D5298540FD',
    '25FF2D6EF2C3CDBD0C5276F6D05C2367819B12F976E73B97E1FDB45AC9F9DBD0',
    '260A78FB5730D2877623C7D2DDCEA633CC89B53E7FD0C57B84F280812BA1EB65',
    '2653EE58BAB626BD2E8076072785BA25EFD313EF1201051AC84FA790C3224324',
    '2745012B5F28A0DE4615F3309057A742130E75D7B568F466D4881DC44B263F39',
    '274AE02C0500CBFA6967255CD32E1C51B2C2D45EF963335484C632FE75936246',
    '2775C6D0ACF32F6EEC541FD73FA4EF2E4169A48D4D2453795BB5491863EE224B',
    '288837B1D3F38ADC860D76622D3398F8C016503622231FAFC3C92EC824F125E4',
    '28979217738B735F3A0E6774172CD7E75096A9A31BDB2EA37DEB8BC0FC29B4BD',
    '298C44F72C2F190375812B838CBE0CA569B3B59701EA48288B17A48080CE31E6',
    '2AD377BC44C789735B2C22B7D5D7552BCD90C27F6B131C2B28C2FEF8A433A0D4',
    '2AD3DA32AD94BD094B78313A67D543CF080494A94DA032BBECA9A13C6C025E6C',
    '2BE1DDD915F20456B7FB074F826A31D7E72F453BC739A23297A4309404DCE15F',
    '2BF229D972CF67CA81917DDB549BBBF9B9DBCCBA23223880737BC2154113AF8F',
    '2DF8369E6F7D81360024CB4F954958A031048E5E8520A8706D9AE21AF51D78F1',
    '2E4CB5BF1EE692CEDA2D607B180881A6C3383D78638E59600F1C98B67B684BF3',
    '2FA6BE15001A7E445DEC89959AE9A78DC565AAFCE064479DC41B319EAD039280',
    '2FAE84610337E0AA5557486E9486279DB6C97C70F7DF3CE007E6856AF94375E3',
    '325809F68C7DA0538D824D57FC62435BB37228D5FF34288D27AA445C95516313',
    '3465258D4EBCC54A157CEA31456A41B6D71E0AF95382F187FE73831DA2D83257',
    '35B9DCE459A8487CC9BC1D17C5DB7ADC509999625C129E4F7555FB7732B2A497',
    '36B42539024B4012A6008E3E71287C12491B7668DEFFADED5A7FB28B982E76E2',
    '37167C93E75393FC836DC84934F41B6952D3D18D6D05E1A3E916E5ABAB7EA2B7',
    '375B57EBD74945AAB88F2004743E44547A8E13E12218D046F89B09F192E41F4B',
    '382562F0135EE4EEA6291B165B248EAED9C3E2579A8ADB0327C346FB2B51DCD1',
    '385C5A60989BB6BD1E4697C3DCD27361E939FB54D67A505312AE814508E3DC9E',
    '38DD2BEC4F24EBC9A81018F6385612F5B3254C817A5243E97330046160338DF4',
    '3BB3262DDF56CB93136CFED23BEDAB96730723EC8209F083F82ED857B272C2B1',
    '3D03D7562F1009EDB48BB1DFAB8BE5E5CAB61695726871609B0C6BC3430561C8',
    '3E49084ECF4C9B812730138F5E93A14FDED34DD32DFA89EF2C70D393D0B0409A',
    '3E93BD684EFF0F68B59C7E8C3B4A6567065058A7DB7EA88F32ADB1369CD131CF',
    '407A019F8E9DFC500DBAF68516D5C42FCC190D3A2E01412248044C0767A0491E',
    '4326335403D612E82BF203E44F958B33E2B003E159F341493D360F4BFB3B077B',
    '43EC593C3CE5DAE10C11916B85089A1BA294D239D37BA5073A0C719B7881E219',
    '449D00241ADCE84E369FD5EB5788AA49DE53532B8315FB061EFF921D83A48B2E',
    '45763310FA8F8B7548C6BF116A274BF4D4159F858C4400B2B1D3F5F0CBA22E91',
    '465956E0A7AFA298D535E8F6FAE916C4F26A6EFB224127AEC996824CF1ECC3F8',
    '47A45A8BA1B931774B98C60493C3A8375D5411FF666F65BF81F28F80545F178C',
    '47D95EC2329463DD43C9E23A896E1A32FB0609DEB826BEA444C19438C5218DD6',
    '483C668CDCFA60B2225221043792CFDBF32A98751D3428B0E35C0EF3D346B390',
    '48C044DFB922818182508CDDDCF5E183EA661E761313C1ADF0411C725E769D71',
    '4B244E7DF53F6171B37990D699D30F7DCBED73BAA72482F09921117F9125858C',
    '4BF87C6E736DFA2E7D868730B80B6A335DFCF7F8C9B01E84CD1605DDF50339BA',
    '4E17EF3E020121D78ABE6747B94D121A22A43CD2320F905C78A74EC3346BE9BE',
    '4EC81C0864D0901ECD416575D8B145AE98F89DD970C3E24AD5647BA28654C4F6',
    '4F9475601DDEA19BD7E5D380D3762313B2FCBEF4F3E63AFFD4AE6BDEA8CC154F',
    '4FF20582F694AB57F2978004DC3B101A2116979C4AE68D1945B77F7C57E6D391',
    '50AD59CAD6129DB45804130DDB48B7365BE20B64818FAB1EF746B61619C5DDA3',
    '5283E62D0FC999C93A08B486C72AF1C8B5E9A53F734302E290E2B93328FEC961',
    '54214041599B2448167C20C3C4B9A53754FE1BFD3376C875BF2FFC3FB1468C96',
    '55091FD30A4E5B570B5416B71CEC474C6E6627BB6E1E3AF8C62371CF2DFEBFDF',
    '552FACF5A4FBE25FCF72DE2D78AD74B2A55013DC5ADBDF0C53CCC7F7E76ED7FF',
    '559DE9927FEABB912189B7DDF44F5EC8E4903DE3E3091BEB7E7F23DFE35FC77C',
    '560A62C2D19729AE2EE1C627CFA915A4E1E6456E532BC0A218F020DE6ED3BEC8',
    '5640C15A2502E1EB513C6A49E0224C755BACF5529A5E4F7BC0917A014D27C31B',
    '585DBAE02AE44E902669888883DF0C2A513953ECE92D315073EDBB9A8712E5BA',
    '59539C3BE799074B3CCBA4A1C45E3C72E970DB58DFDBDE4E5989546097909E1B',
    '5B6E0B6BF7E6F433BA41BEBB1B80B3BC2486D1F6506320431A34281923CDF44B',
    '5BEFE2E2FFF929793E78B259B53D0E748DACCDBB49000F53AD58A583709A1BCE',
    '5C69C1C13468DCC4A4774E1BD6F3314DEE3C7E5EA3BC9D818DCA25124D9390A9',
    '5DB04737A5BFF7F24D4C6CCD19D2E197DDFB6267D1717D95EBC1DA2C793341FD',
    '60BE2CBE05A8B0FE02D3D3F85F0DB32E7E2FFEA37A25C84367F0487B6F1BABC4',
    '6110F9081D60436E4225C357669A1B2C9CC88E68EBEE9D4FF8D0380C51C3CF8C',
    '6227D3D610EC3E3A079731BB5E3498E6970FA3B66A8AE1FA409B571B3A86EADC',
    '62F6176DE9B8DC1E4F592455A21A2BAD9A2230D0FE1BB23C6BF92E4E9D33DEB0',
    '640C526ADCC5816AA350621AE498DBE1AE5961E6D6734211E94A8AAA5E9AE575',
    '65D0A303BF0C34F933DB772B90372B017D402BC10F0225E3E15F9AD41C2D1834',
    '6683984DDEE03E1B5A319E6EBB00B3F7E6A0D19A0B1008AB940776DF6EDC1655',
    '683F87310574CDD552D2D81AE97BB61B9CF53B16745298304C49D39795BE7D3B',
    '689460C062FCC45770A01B539EF7D450EA6456F617C928517762A3F23AF0DED7',
    '6A1C35F68F7F0C4C33C6683BF6E4517A60CC72A8F7B64DE031DF7F8CEECB6E77',
    '6B296DAFC66AC150466AD1CE5BD412C675BCBFF0758CDFFE9818FF58842061B1',
    '6B38F2A827FC232C2214688D3447AEB38C8C10FA8155883CCCF584AFA1F292E5',
    '6B52C420F655BCF44A89E5E27C27AC10BABEAD5BB036005AC78860EF28504055',
    '6C93D30C4B20F344C052754D4B3DEB33842DA40792F2AF2D8D172AFF81830FFC',
    '6CE93755325C2124B31EADD3F615B12E6B6AB89897B3E9C95D3FDE9497575AFA',
    '6CF10969D6B6EE4EAD93BD431734624CB05ACF9AF6C19DF73EAA7B1D3A9F1F0C',
    '70046DF77EF7EDF2A4E04041A56E545B097DA4FC4F24F59A3D10035D10BCD77A',
    '70292B78F92CDFDCF12CB06ED8B521D53208ED210F1E58B5630B2B82336814E8',
    '722C85DA79CBD38B8235EEE6888C8E2D1E05D12286451687111A6E762630EB01',
    '72CF280F8AF9A56CD0DE1C9678F161F43CCF267779AE3784E5F41BF762107405',
    '75075D961028A9CB7E8AF9451E4FDC7E3651232FC7856DF4DF639002EA341F5F',
    '76C560B3D1A92F391F6FF21124ED249AA8158F05301B659D6F5924983E5CA566',
    '7709DBB1AA6A9951F75689AC1252B134A822C58E33138D218BE5A83B1989B647',
    '78A6CF25C81824F98A361046F3706DD8DB140A9600C356A209933F0A02270F9E',
    '7AEEFBE6F1C95644883BCEC1DC602B045FF9A8D5D3949F3C28480F67A486B424',
    '7C4D776B5BB73A5B3D08BE07954FFAC364C07EE3A7153071EA006F57F05FC163',
    '7DB8840D23E6AB9E2CB09640EE0A64D6273CC5A0DD0064CCAC70BDA706BA5D51',
    '7E5F8D9073C34F4262F093E7B8CF8EB89E46C200E4EC1547AEA5FF1E772A86B6',
    '7FD60BFBD946490B9094BBB9AA881B87D4D03F151F102800659686FBB1FF598D',
    '801C1A4E7EB0CE3058E68CF3A2B733348C8D1895B2DB28C265898F67E70C3128',
    '80593139B20AEF7199317ED5DDC923202FADBDEB78E297CC2FB913676BC845EC',
    '80C1946AFF84DF7002C52A36BEBE9456D415D31A60277A33497A5E33298E787D',
    '826BE36C4DB799F5E6ABF3A5D5D4A1F436C4C707B9E61A3919418EA0752E9468',
    '827A371355166BCEDB3667576D9FB157A3A9F7CAB1E0023701542CEB8CFA45E1',
    '83137ACB816F8C37E33DA45DD974B040E42A5319A56C2666FEA8904639F10563',
    '8354EFCED90F148D102694D6D308D1F7B7B0ECB9C9683CD63BF845C5D8F46C2A',
    '83622F114F433FA2EEBE977AD6E9D8B5C66A9B1744AD63DBE11CD7F6889E8268',
    '83CB839238C69CA120F468696964306E68F4204A90DD96EC771A6AEFF1128BAC',
    '83DAEB9D40EEEE18C71008E59F32FC88A2234BD13DB69310F1D687560FBA4D38',
    '8441BC3BED9E648BBB28910B4E73D758DE1E29C46135BD60C78F033EB9A3E151',
    '86049C65932CF81B218F79BAA98752F8E74F12F976FF565E2B24C6D2ED5B86C7',
    '870C884D6ECD395B8E6A95AAE9A0B0209D7275DB1E348B0252A2AC400DB79012',
    '87465549DE319FFEABF09D5D99A53939B4DCDE7A26D6C9D084480DF3A19A97B8',
    '87C239C33D571CEB1917270D7C5C85000B096B5B731242E2473C8A77E93C5D89',
    '87D6C6783A06807E6D2CE88785209D5E5D70B1C65402E2B751C2B2D2734A9E2E',
    '8A228AA309A9830CBA0EC0AD675B4768A79BD59470DC6DD451BB47594DABA7BB',
    '8A5D48A0902A03DB940908CC7728FACCB7278E1DE229C93B0A1F3069B4455800',
    '8DA3ACDFF5E0C96295C2792A94616BED27BA24A382F6F740C3B62378EAE0ADD5',
    '8EB19629B6A0D6D972FAF04819BAD25F7C690325AA4F5F51126555B3AC8FC41C',
    '921037E451DA0815BA3189CDF1120AB6786E4DDC82A4CFC996172EFF25A17E14',
    '93818179C2D2A30296B04DF410AF305F7E089AC754A77C77E32CD205750C693F',
    '954D206FD4D7D1A6539DFA05FE75A9BE4A90B34A99E7386CF5EE1B0DCB7BD28E',
    '970006BC2829466874A9F72AB83A848E50204F5BFC26F2B3C5F6D28D0E9C3612',
    '9A38D3C8973D5DFB08F9326897BDD2F92A242802D7BC9AD75E20D2505762669B',
    '9C4CD689233D90F517370B79178E3F378912A291097F1568C6FF6BCC964A69F9',
    '9D50291D03A29E63BC899B9A347156A2CF11526F421A961E26927112C2F8BD5A',
    '9D94302D9397CAF17C40AD0755848F8BE6E879C636B5F5A63FD4E8985E0B8849',
    'A07456420946301777AE108436963711DABD9D0FA3C163A16F16308A8C223FD6',
    'A343237C621E5C0EDBA33C13FCC9DC5B9CAB416CE6A143EB1DAF244C61DA76E7',
    'A3AA43C3D1C8C37B5E73005B2542C0193F7B10BF1B2F614BEACC91C9C2F7FECD',
    'A44793003C99169A1003DFC91DE8A2EF239D370BDEBD8C055D3AB136FC18ECD9',
    'A5BE59D72C3AE4CA7FA3A038646660439309773C9D2681D393DC8D38BD6F5B47',
    'A702D9F0247B6E0157AE9282DB87D64AB08ABDB7F82CBBC5856F7FFD155E4869',
    'A89E961434950F52DF4E6F3CDBD023041A974FC597259DF6D58D1C977FC048E2',
    'A9EBDE5E13E944DB1122BA9D86CF72E75020FC3D7CD5240BB5A30CC65AC66E8F',
    'AA040A2F97668D78087D430D07B43190384D602A1CC4311056FFFEE1F263574B',
    'AB822EC71874B37F01021545391E078A6208E1E47FD585E78915752BB7B1BF1E',
    'ABED11C8F6D9AD703BB7F585A7DAF6ECAA98448B49D0C5A2091B16DB2999BD4A',
    'AC10383ADCB472C9588618F0192C5D1829091B266C29D7C890E324E60F82863C',
    'ACE91535C15ED401ADB8A9137BED21AF70313C2D12D368A2AD7A34508EF33F60',
    'ACF37F427B9D4ACE6FD72A70747453B3ECD9ACB2B375CE62F58906BBDFA3FFF1',
    'ADA407B632D20C677C4AA1B44809801ACD37A5432692153FD5C859E3BDA47931',
    'B33932B60CD2657A9942F0743A98186DC6E807552BB34681AC042095BA2F72C5',
    'B46E036D3105BE9A95FE6B5D757188A517B1AA397F717DC422E64C2F23B1166F',
    'B7F62BE09454BA1BCACA9619EEABF3F13E9982B1EF38C329AD244CED3784B641',
    'BB3060CA255A19126325C0883958024CDD763DAD81D8F923E1A6D28B8E9DA1A1',
    'BB9550C093E1C16070D3EBA9A37C1232C1445F6D8F2EE489AA08B2BCE7365B8C',
    'BBEA95A0796D43030B78C55AE17D9E07786AE961021736DF4F71A94211D3F8A5',
    'BC17C6647D205F7D09AEEEC7608D7FC164EC0F944B6BCB6A8A2392252B41EE41',
    'BD36C14CA99A29AEE68B72D8198F6750BC47745AF3F960948D3808BE5AEB62D4',
    'BF2EF596CF9423E16B7509993CA432AF51CE6E3FB1EA2022142F9B18890A650E',
    'BF3A328078ED0DB12B5491D4779B6FD5FFCC46F472D436AF1FB590F1F583B152',
    'C291A53C54D734F9F47BD26E25454B87C588346E5DA6882F84F9AB6A538086A0',
    'C2F42B5A8AAA6D71F31D21AF330F1F5ACD8603582C7204C6E9967551F67D3184',
    'C3188DB181A54E4D350F4A421CA5B360F9D720A4D7A0B98F1BBC592DE1E7BD89',
    'C4E37693F611AC0B653CA50BD73996BC0BAA51016C5750B09C7D9B8927527880',
    'C531D883FD2B44F5760837A344CD128CA0463FB39F1D7E31A4752A17DBF0D9C7',
    'C5ACA83423C53AB8558CDD83834DCF306444D2CACC734ADEA2CB882CB9C0E0F7',
    'C8B64603C049AE8C92DC86051BE90CA321E30CECBC749ADE3762BD74EE9F664F',
    'CA13A5E80D8ED8689BD851E141AADA85568A1AC805A9FC2A1614201C0E471AAC',
    'CD6659F05F8CAA943AF23ED51C19B48C40E96C1CFDB998033B6C36FD2B4565CC',
    'D10BE7CDED98DF3CA9D88B16A0684AD045116B48BF11F3790E1872C4D1E051FC',
    'D1C0189A0A9F78147F4BFDDF7D6FE79B84D210C61AC3C4B621F32FF5334559E7',
    'D33DD5C1A35FC6DF105912B1AC678538DFF4BE42E6E899479F86794F8C66E14A',
    'D5070485AAA765C44F107E2A4DFDF88EBE2F60C0E0600AB5B38035A02A403203',
    'D74C9FEB2DDC3E8B44BEDA114FB41656CCDBA724C82BFCC8D943CB8483ABB8B6',
    'D9730A6A3E193AE281DBF3E919E4137C3E01AEC3AA0B5FA75DBFDAE9339D76D4',
    'DB3A02AAD3C0194DBAF76DF575E36775DCC0D2561409884BF8BBCB2445CE25E0',
    'DC917DAC063C85DB5D8251F4A10B566A722AD370345FC33D08A0EC329EFC0C19',
    'DD816B4C63ABE2DA7BE5F1F3791C2F8A6C707676220029FC4D3D5F8182213065',
    'DDD0E1947AC26228FA6E7F5DDCBA4C1B3B63DF265C85EE1965356125E55D05D7',
    'DEBB39BB923A1CC5E8AD54A8AC552A8561C0F6D7800D0393B1D61792825D7DD8',
    'E072D5BD40E3009F03D0B40898BD6DABE5E3EE52F71983C8B0AFB3039A4E69BC',
    'E2F9D3E803E85F27EE378BA1DF27B7789F437603CE06EEB2A88E19E4465FC4F7',
    'E3A3FA23A42CAE6BA5735F699F89007DA9BC7E7D346C1549C3F60A68175AAD41',
    'E75BA7BE025B1EE2D73EC613D9A130965F1E7F152EB89843B3DC98C4467DE023',
    'E93F80E1B75F89DB803DE5FFA08A3337D33B54FEE6EA4381DDE0EF652D38D7CC',
    'E968DA8360DE9FB0F5A3E47BE92B2950CAEE8009C6CA7EE39E18AD80B8DA2CD4',
    'E99EF61D8CE717F0B383EFC653A0F6A34316A9FDFBA4DD8197B62AAD8F02F10B',
    'EA84670838A4E131C9A705B6046696A77624E191DC58FE7431EE3CB2242D1E99',
    'ECA05DE6E36B54564A68301192F164482E9C44AD831C0F8C44B8C7FA42655E78',
    'EE8E11FEBFEB1F887EDFA590244872C380936D56A2FE0B77CEBEBFD84C54E4C7',
    'EEB45B98BE2B44CA904B92B6445698749E691F3852A5896023BF6C4434317EB1',
    'F0072ADD02AEDFB0DF277492BAD3E7FA4DD9C4E64FBD45B8064ED6710BCE835D',
    'F1D7DB0EF0B319E00EA4A3F6AC732846E7D6A5C048F6DD359C3AD0746BC2296B',
    'F234762BC09CF3F17BA1C7794775B2BF87A0023652E0C65BAC09EFA93A69486B',
    'F3841421B6D0EDCCF4F426D2A955A4B711757E772DA9CF79A88E475A1F706F47',
    'F56243B65045D0EEEDE6BBE97B8BA486D2AAF317501EECE143E89821A27E1E34',
    'F691CDDCBAA8EC4AEB1EDEB0AEF9363A604D090169FC511FF27E5278CF3F5100',
    'F6B54BF486436B550F313C3A7A622F8F1DCFF2060EBFEAF442AED463289E0DE1',
    'F952CDC36610B8ED0B3F2934E6DB5609297709AC76E9812368BA746261AEF61B',
    'F973F64519656742297C8626DB66C6946612B714F2B1CFD5EA0FECFF7D8354CE',
    'FA55DCF5510ED5B60201D6989AD848BCDBEC3B539625867477E25BF9B0AB76C2',
    'FA9F0CE20E282D17300461B17CD2DBEAD1B97835AF657DDF357BDC353248C1C6',
    'FC0299B4C18F4163FF1992539DE65EA690C5BD22A2B436B67CE99D6F684922B8',
    'FD97A479ABA4DC3F5BC13B634ED78D4E00812D52F843A57A1409EBA5B142FA90',
    'FF09EEA2D626FA1A217C95E784471EA8906BEED35DD0040E25A7A6B979334D92'
)
$Staging = $false

# The parts you can switch. Files that work as a pair stay together.
$Files = @{
    Ground   = @('terrain_fs.dxil', 'terrain_fs_sheet.dxil', 'terrain_culvert_fs.dxil', 'sheet_fs.dxil')
    Rocks    = @('rock_fs.dxil')
    Dirt     = @('grain_fs.dxil', 'grain_vs.dxil', 'clump_vs.dxil', 'clod_fs.dxil')
    Grass    = @('grass_fs.dxil', 'grass_vs.dxil', 'grass_tuft_fs.dxil')
    Trees    = @('tree_fs.dxil', 'tree_fade_fs.dxil')
    Machines = @('mesh_fs.dxil', 'mesh_fade_fs.dxil', 'mesh_paint_fs.dxil', 'mesh_paint_fade_fs.dxil', 'part_fs.dxil', 'part_fade_fs.dxil')
    Glass    = @()      # part of Machines
    People   = @('skin_tex_fs.dxil', 'skin_tex_fade_fs.dxil')
    Water    = @('water_fs.dxil', 'water_patch_fs.dxil', 'water_patch_culvert_fs.dxil')
}
$Parts = @('Ground', 'Rocks', 'Dirt', 'Grass', 'Trees', 'Machines', 'Glass', 'People', 'Water')
$PartName = @{ Ground = 'Ground'; Rocks = 'Rocks'; Dirt = 'Loose dirt'; Grass = 'Grass'; Trees = 'Trees'; Machines = 'Machines'; Glass = 'Clear glass'; People = 'People'; Water = 'Water' }

# The values you can change.
$Values = @('Light', 'Clouds', 'Dof', 'Blur', 'Sharp', 'Bright', 'Colour', 'Paint', 'View', 'Range', 'Dense')
$ValueName = @{ Light = 'Light quality'; Clouds = 'Cloud quality'; Dof = 'Depth of field'; Blur = 'Motion blur'; Sharp = 'Sharpness'; Bright = 'Brightness'; Colour = 'Colour'; Paint = 'Paint shine'; View = 'View distance'; Range = 'Grass distance'; Dense = 'Grass density' }
$Choices = @{
    Light  = @('Off', 'Low', 'Medium', 'High', 'Ultra')
    Clouds = @('Off', 'Low', 'Medium', 'High')
    Dof    = @('Off') + @(1..10 | ForEach-Object { "$($_ * 10)" })
    Blur   = @('Off') + @(1..10 | ForEach-Object { "$($_ * 10)" })
    Sharp  = @('Off', '25', '50', '75', '100')
    Bright = @(0..8 | ForEach-Object { "$(80 + $_ * 5)" })
    Paint  = @('0', '25', '50', '75', '100')
    View   = @('Foggy', 'Normal', 'Far', 'Farther', 'Max')      # how much haze is in the way of far things
    Range  = @('25', '50', '75', '100')                         # how far out grass is drawn, 100 = the game's own
    Dense  = @('0', '25', '50', '75', '100')                    # how much grass there is, 100 = the game's own
    Colour = @(0..8 | ForEach-Object { "$(60 + $_ * 10)" })
}
# These need the light step, so they do nothing while Light quality is Off.
$NeedsLight = @('View', 'Dof', 'Blur', 'Dirt', 'Water', 'Glass')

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
    $solid = '_solid'; if ($lit -and $set.Glass -eq 'On') { $solid = '' }      # see-through windows need the light step
    foreach ($p in $Parts) {
        $from = 'backup'
        if ($set[$p] -eq 'On' -and ($lit -or $NeedsLight -notcontains $p)) { $from = 'on' }
        foreach ($name in $Files[$p]) {
            $plan[$name] = "$from\$name"
            if ($from -eq 'on' -and $Staging -and $OwnStaging.ContainsKey($name)) { $plan[$name] = "staging5\$name" }
            if ($from -eq 'on' -and ($p -eq 'Machines' -or $p -eq 'People')) { $plan[$name] = "paint\$($set.Paint)$solid\$name" }
            if ($name -eq 'grass_vs.dxil' -and ($set.Range -ne '100' -or $set.Dense -ne '100')) {
                $thin = ''; if ($set.Dense -ne '100') { $thin = "_$($set.Dense)" }
                if ($from -eq 'on') { $plan[$name] = "paint\grass$($set.Range)$thin\$name" } else { $plan[$name] = "paint\grass$($set.Range)$($thin)own\$name" }
            }
        }
    }
    $plan['outline_fs.dxil'] = 'backup\outline_fs.dxil'
    if ($lit) {
        $dof = $set.Dof; if ($dof -eq 'Off') { $dof = '0' }
        $view = ''; if ($set.View -ne 'Normal') { $view = "_v$($set.View)" }
        $plan['outline_fs.dxil'] = "light\$($set.Light)_$dof$view.dxil"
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
    if ($set.Count -gt 0 -and -not $set.ContainsKey('Paint')) { $set.Paint = '50' }      # saved by an older version
    if ($set.Count -gt 0 -and -not $set.ContainsKey('View')) { $set.View = 'Normal' }
    if ($set.Count -gt 0 -and -not $set.ContainsKey('Range')) { $set.Range = '100' }
    if ($set.Count -gt 0 -and -not $set.ContainsKey('Dense')) { $set.Dense = '100' }
    if ($set.Count -gt 0 -and -not $set.ContainsKey('Glass')) { $set.Glass = 'On' }
    if ($set.Count -eq $Values.Count + $Parts.Count) { return $set }
    return $null
}

# Reads what is in the game right now. Used the first time, before
# anything is saved.
function Read-Game($ours) {
    $set = @{ Light = 'Off'; Clouds = 'Off'; Dof = 'Off'; Blur = 'Off'; Sharp = 'Off'; Bright = '100'; Colour = '100'; Paint = '50'; View = 'Normal'; Range = '100'; Dense = '100' }
    $is = { param($name) $ours[(Get-Print (Join-Path $Shaders $name))] }
    $f = & $is 'outline_fs.dxil'
    if ($f -match '^light\\([A-Za-z]+)_(\d+)(_v([A-Za-z]+))?\.') { $set.Light = $Matches[1]; if ($Matches[2] -ne '0') { $set.Dof = $Matches[2] }; if ($Matches[4]) { $set.View = $Matches[4] } }
    $f = & $is 'grass_vs.dxil'; if ($f -match '^paint\\grass(\d+)(_(\d+))?') { $set.Range = $Matches[1]; if ($Matches[3]) { $set.Dense = $Matches[3] } }
    $f = & $is 'sky_fs.dxil';       if ($f -match '^clouds\\(\w+)') { $set.Clouds = $Matches[1] }
    $f = & $is 'composite_fs.dxil'; if ($f -match '^blur\\(\d+)') { $set.Blur = $Matches[1] }
    $f = & $is 'fxaa_fs.dxil'
    if ($f -match '^picture\\(\d+)_(\d+)_(\d+)\.') { $set.Bright = $Matches[2]; $set.Colour = $Matches[3]; if ($Matches[1] -ne '0') { $set.Sharp = $Matches[1] } }
    $f = & $is 'mesh_fs.dxil'; if ($f -match '^paint\\(\d+)') { $set.Paint = $Matches[1] }
    foreach ($p in $Parts) {
        $set[$p] = 'Off'
        if ($p -eq 'Glass') { if ($f -notmatch '_solid') { $set.Glass = $set.Machines }; continue }
        if ((& $is $Files[$p][0]) -match '^(on|staging5|paint|old)\\') { $set[$p] = 'On' }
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
    if ($level -eq 'Off' -and ($Now.Range -ne '100' -or $Now.Dense -ne '100')) { return $false }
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
        if ($level -eq 'Off') { $change.Bright = '100'; $change.Colour = '100'; $change.View = 'Normal'; $change.Range = '100'; $change.Dense = '100' }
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
    foreach ($d in Get-ChildItem -LiteralPath (Join-Path $Here 'paint') -ErrorAction Stop) {
        foreach ($f in Get-ChildItem -LiteralPath $d.FullName -Filter *.dxil -ErrorAction Stop) { $ours[(Get-Print $f.FullName)] = "paint\$($d.Name)\$($f.Name)" }
    }
    foreach ($h in $OldOurs) { $ours[$h] = 'old\cherry.dxil' }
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
