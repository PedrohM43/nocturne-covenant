$ErrorActionPreference="Continue"
$Copy="C:\Users\King\Downloads\p1_MUSE_510"
$Godot="C:\Users\King\AppData\Local\Programs\Godot\Godot_v4.7.2-stable_win64_console.exe"
$Profile="$Copy\build\Muse510\testes\profile_qa510"
$env:APPDATA=$Profile
$realGodot=Join-Path ([Environment]::GetFolderPath("ApplicationData")) "Godot"
$profGodot=Join-Path $Profile "Godot"
New-Item -ItemType Directory -Force $profGodot,"$Copy\build\Muse510\Windows","$Copy\build\Muse510\Android" | Out-Null
$tplLink=Join-Path $profGodot "export_templates"
$tplItem=Get-Item $tplLink -ErrorAction SilentlyContinue
if($tplItem -and -not $tplItem.LinkType -and -not (Get-ChildItem $tplLink -ErrorAction SilentlyContinue)){ Remove-Item $tplLink -Force }
if(-not (Test-Path $tplLink)){
  $tplReal=Join-Path $realGodot "export_templates"
  if(Test-Path $tplReal){ New-Item -ItemType Junction -Path $tplLink -Target $tplReal | Out-Null; "JUNCTION templates" }
}
Get-ChildItem $realGodot -Filter "editor_settings*.tres" -ErrorAction SilentlyContinue | ForEach-Object { Copy-Item $_.FullName (Join-Path $profGodot $_.Name) -Force }
& $Godot --headless --path $Copy --export-release "Windows Desktop" "$Copy\build\Muse510\Windows\NocturneCovenant.exe" *> "$Copy\build\Muse510\testes\export_windows.log"
"EXPORT_WIN exit=$LASTEXITCODE"
Get-Item "$Copy\build\Muse510\Windows\NocturneCovenant.exe" -ErrorAction SilentlyContinue | ForEach-Object { "EXE_BYTES=$($_.Length)" }
$exe="$Copy\build\Muse510\Windows\NocturneCovenant.exe"
if(Test-Path $exe){
  & $exe --headless -- --self-test="C:/Users/King/Downloads/p1_MUSE_510/build/Muse510/testes/selftest_windows510.json" *> "$Copy\build\Muse510\testes\selftest_windows510.log"
  "EXE_SELFTEST exit=$LASTEXITCODE"
  $j=Get-Content "$Copy\build\Muse510\testes\selftest_windows510.json" -Raw -Encoding UTF8 -ErrorAction SilentlyContinue | ConvertFrom-Json
  if($j){ $ok=@($j.steps|Where-Object passed).Count; "EXE_PASSED=$ok/$($j.steps.Count) ALL=$($j.all_passed)"
    $j.steps|Where-Object{-not $_.passed}|ForEach-Object{"EXE_FAIL $($_.step): $($_.detail)"} }
  Select-String -Path "$Copy\build\Muse510\testes\selftest_windows510.log" -Pattern "SCRIPT ERROR|SHADER ERROR|Parse Error|^ERROR" | ForEach-Object { "LOGERR $($_.Line)" }
}
& $Godot --headless --path $Copy --export-debug "Android" "$Copy\build\Muse510\Android\NocturneCovenant.apk" *> "$Copy\build\Muse510\testes\export_android.log"
"EXPORT_ANDROID exit=$LASTEXITCODE"
Get-Item "$Copy\build\Muse510\Android\NocturneCovenant.apk" -ErrorAction SilentlyContinue | ForEach-Object { "APK_BYTES=$($_.Length)" }
Get-Content "$Copy\build\Muse510\testes\export_android.log" -Tail 8
"C_FREE_GB="+[math]::Round((Get-PSDrive C).Free/1GB,2)
