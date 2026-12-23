$ErrorActionPreference="Continue"
$Copy="C:\Users\King\Downloads\Nocturne Covenant\01 Atual\p1_MUSE_518"
$Godot="C:\Users\King\AppData\Local\Programs\Godot\Godot_v4.7.2-stable_win64_console.exe"
$Profile="$Copy\build\Muse518\testes\profile518"
$env:APPDATA=$Profile; $env:LOCALAPPDATA=$Profile
$realGodot="C:\Users\King\AppData\Roaming\Godot"
$profGodot=Join-Path $Profile "Godot"
New-Item -ItemType Directory -Force $profGodot,"$Copy\build\Muse518\Windows","$Copy\build\Muse518\Android" | Out-Null
$tplLink=Join-Path $profGodot "export_templates"
if(-not (Test-Path $tplLink)){ $tplReal=Join-Path $realGodot "export_templates"; if(Test-Path $tplReal){ New-Item -ItemType Junction -Path $tplLink -Target $tplReal | Out-Null } }
Get-ChildItem $realGodot -Filter "editor_settings*.tres" -ErrorAction SilentlyContinue | ForEach-Object { Copy-Item $_.FullName (Join-Path $profGodot $_.Name) -Force }
& $Godot --headless --path $Copy --export-release "Windows Desktop" "$Copy\build\Muse518\Windows\NocturneCovenant.exe" *> "$Copy\build\Muse518\testes\export_windows.log"
"EXPORT_WIN exit=$LASTEXITCODE"
Get-Item "$Copy\build\Muse518\Windows\NocturneCovenant.exe" -ErrorAction SilentlyContinue | ForEach-Object { "EXE_BYTES=$($_.Length)" }
$exe="$Copy\build\Muse518\Windows\NocturneCovenant.exe"
if(Test-Path $exe){
  & $exe --headless -- --self-test="C:/Users/King/Downloads/Nocturne Covenant/01 Atual/p1_MUSE_518/build/Muse518/testes/selftest_windows518.json" *> "$Copy\build\Muse518\testes\selftest_windows518.log"
  "EXE_SELFTEST exit=$LASTEXITCODE"
  $j=Get-Content "$Copy\build\Muse518\testes\selftest_windows518.json" -Raw -Encoding UTF8 -ErrorAction SilentlyContinue | ConvertFrom-Json
  if($j){ $ok=@($j.steps|Where-Object passed).Count; "EXE_PASSED=$ok/$($j.steps.Count) ALL=$($j.all_passed)"; $j.steps|Where-Object{-not $_.passed}|ForEach-Object{"EXE_FAIL $($_.step): $($_.detail)"} }
}
& $Godot --headless --path $Copy --export-debug "Android" "$Copy\build\Muse518\Android\NocturneCovenant.apk" *> "$Copy\build\Muse518\testes\export_android.log"
"EXPORT_ANDROID exit=$LASTEXITCODE"
Get-Item "$Copy\build\Muse518\Android\NocturneCovenant.apk" -ErrorAction SilentlyContinue | ForEach-Object { "APK_BYTES=$($_.Length)" }
"C_FREE_GB="+[math]::Round((Get-PSDrive C).Free/1GB,2)
