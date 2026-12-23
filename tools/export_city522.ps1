$ErrorActionPreference="Continue"
$Copy="C:\Users\King\Downloads\Nocturne Covenant\01 Atual\p1_CITY_522"
$Godot="C:\Users\King\AppData\Local\Programs\Godot\Godot_v4.7.2-stable_win64_console.exe"
$Profile="$Copy\build\City522\testes\profile522"
$env:APPDATA=$Profile; $env:LOCALAPPDATA=$Profile
$realGodot="C:\Users\King\AppData\Roaming\Godot"
$profGodot=Join-Path $Profile "Godot"
New-Item -ItemType Directory -Force $profGodot,"$Copy\build\City522\Windows","$Copy\build\City522\Android","$Copy\build\City522\testes" | Out-Null
$tplLink=Join-Path $profGodot "export_templates"
$tplReal=Join-Path $realGodot "export_templates"
if((Test-Path $tplLink) -and -not (Get-Item $tplLink).LinkType -and @(Get-ChildItem $tplLink -Recurse -File -ErrorAction SilentlyContinue).Count -eq 0){ Remove-Item $tplLink -Recurse -Force }
if(-not (Test-Path $tplLink) -and (Test-Path $tplReal)){ New-Item -ItemType Junction -Path $tplLink -Target $tplReal | Out-Null }
Get-ChildItem $realGodot -Filter "editor_settings*.tres" -ErrorAction SilentlyContinue | ForEach-Object { Copy-Item $_.FullName (Join-Path $profGodot $_.Name) -Force }
& $Godot --headless --path $Copy --export-release "Windows Desktop" "$Copy\build\City522\Windows\NocturneCovenant.exe" *> "$Copy\build\City522\testes\export_windows.log"
"EXPORT_WIN exit=$LASTEXITCODE"
$exe="$Copy\build\City522\Windows\NocturneCovenant.exe"
Get-Item $exe -ErrorAction SilentlyContinue | ForEach-Object { "EXE_BYTES=$($_.Length)"; "EXE_SHA256="+((Get-FileHash $_.FullName -Algorithm SHA256).Hash) }
if(Test-Path $exe){
  $st="$Copy\build\City522\testes\selftest_windows522.json"
  & $exe --headless -- --self-test="$($st -replace '\\','/')" *> "$Copy\build\City522\testes\selftest_windows522.log"
  "EXE_SELFTEST exit=$LASTEXITCODE"
  $j=Get-Content $st -Raw -Encoding UTF8 -ErrorAction SilentlyContinue | ConvertFrom-Json
  if($j){ $ok=@($j.steps|Where-Object passed).Count; "EXE_PASSED=$ok/$($j.steps.Count) ALL=$($j.all_passed)"; $j.steps|Where-Object{-not $_.passed}|ForEach-Object{"EXE_FAIL $($_.step): $($_.detail)"} }
}
& $Godot --headless --path $Copy --export-debug "Android" "$Copy\build\City522\Android\NocturneCovenant.apk" *> "$Copy\build\City522\testes\export_android.log"
"EXPORT_ANDROID exit=$LASTEXITCODE"
$apk="$Copy\build\City522\Android\NocturneCovenant.apk"
Get-Item $apk -ErrorAction SilentlyContinue | ForEach-Object { "APK_BYTES=$($_.Length)"; "APK_SHA256="+((Get-FileHash $_.FullName -Algorithm SHA256).Hash) }
"C_FREE_GB="+[math]::Round((Get-PSDrive C).Free/1GB,2)
