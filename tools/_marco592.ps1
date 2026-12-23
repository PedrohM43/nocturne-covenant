$p = "C:\Users\King\Downloads\Nocturne Covenant\01 Atual\p1_VISUAL_523"
$Godot = "C:\Users\King\AppData\Local\Programs\Godot\Godot_v4.7.2-stable_win64_console.exe"
$Profile = "$p\build\Fase592\profile592"
$env:APPDATA = $Profile; $env:LOCALAPPDATA = $Profile
$te = "$p\build\Fase592\testes"
$dep = "$p\build\Fase592\depois"
Add-Content -Path "$p\PROGRESSO_CONTINUO.md" -Encoding UTF8 -Value "- Comando no PC (5.92): marco 5.92 - export Windows/Android para build\Fase592 (sem tocar no 5.91), QA existentes cidade25/navegacao29/expedicao12, QA cidade592 final, autoteste no EXE novo, hashes."
# Perfil isolado conferido antes de exportar/gravar.
Get-ChildItem -Path $Profile -Recurse -Include 'save.json','settings.json','save_qa.json' -File -ErrorAction SilentlyContinue | ForEach-Object {
  $c = Get-Content -Raw $_.FullName
  $q = if ($c -match '"city_quality"\s*:\s*"([^"]+)"') { $Matches[1] } else { '?' }
  $r = if ($c -match '"reduced_motion"\s*:\s*(true|false)') { $Matches[1] } else { '?' }
  "PERFIL $($_.Name) quality=$q reduced=$r"
}
# Export adaptado de export523.ps1 com destino Fase592 (5.91 preservado).
$realGodot = "C:\Users\King\AppData\Roaming\Godot"
$profGodot = Join-Path $Profile "Godot"
New-Item -ItemType Directory -Force $profGodot,"$p\build\Fase592\Windows","$p\build\Fase592\Android",$te | Out-Null
$tplLink = Join-Path $profGodot "export_templates"
$tplReal = Join-Path $realGodot "export_templates"
if ((Test-Path $tplLink) -and -not (Get-Item $tplLink).LinkType -and @(Get-ChildItem $tplLink -Recurse -File -ErrorAction SilentlyContinue).Count -eq 0) { Remove-Item $tplLink -Recurse -Force }
if (-not (Test-Path $tplLink) -and (Test-Path $tplReal)) { New-Item -ItemType Junction -Path $tplLink -Target $tplReal | Out-Null }
Get-ChildItem $realGodot -Filter "editor_settings*.tres" -ErrorAction SilentlyContinue | ForEach-Object { Copy-Item $_.FullName (Join-Path $profGodot $_.Name) -Force }
$exe = "$p\build\Fase592\Windows\NocturneCovenant_592.exe"
& $Godot --headless --path $p --export-release "Windows Desktop" $exe *> "$te\export592_windows.log"
"EXPORT_WIN exit=$LASTEXITCODE"
$apk = "$p\build\Fase592\Android\NocturneCovenant_592.apk"
& $Godot --headless --path $p --export-debug "Android" $apk *> "$te\export592_android.log"
"EXPORT_ANDROID exit=$LASTEXITCODE"
foreach ($qa in @(@("qa_city521","cidade25"),@("qa_city522","navegacao29"),@("qa_expedition5211","expedicao12"))) {
  $out = "$te\marco592_$($qa[1]).json"
  & $Godot --path $p --resolution 1280x720 --audio-driver Dummy "res://tools/$($qa[0]).tscn" -- --qa-profile "--out=$out" *> "$te\marco592_$($qa[1]).log"
  if (Test-Path $out) { $j = Get-Content $out -Raw | ConvertFrom-Json; "QA $($qa[1]) exit=$LASTEXITCODE passed=$($j.passed)/$($j.total) all=$($j.all_passed) orphans=$($j.orphans)" } else { "QA $($qa[1]) exit=$LASTEXITCODE SEM_JSON" }
}
& $Godot --path $p --resolution 1280x720 --audio-driver Dummy "res://tools/qa_city592.tscn" -- --qa-profile "--out=$te\qa_city592_depois.json" "--shots=$dep" --tag=depois *> "$te\qa_city592_depois.log"
"QA_CITY592_FINAL exit=$LASTEXITCODE"
Select-String -Path "$te\qa_city592_depois.log" -Pattern '^(FAIL|QA_CITY592)' | ForEach-Object { $_.Line }
$proc = Start-Process -FilePath $exe -ArgumentList "-- --self-test=`"$te\selftest592_exe.json`"" -Wait -PassThru
"SELFTEST_EXE exit=$($proc.ExitCode)"
$glog = "$Profile\Godot\app_userdata\Nocturne Covenant\logs\godot.log"
if (Test-Path $glog) {
  Select-String -Path $glog -Pattern '"all_passed":true' | Select-Object -Last 1 | ForEach-Object { "EXE godot.log all_passed=true" }
  Select-String -Path $glog -Pattern 'mao_592_limites_globais|cidade_592_ultrawide' | Select-Object -Last 2 | ForEach-Object { "EXE_STEP $($_.Line.Trim())" }
}
Select-String -Path "$te\marco592_*.log","$te\qa_city592_depois.log","$te\export592_*.log" -Pattern "SCRIPT ERROR|Parse Error" -ErrorAction SilentlyContinue | Select-Object -First 8 | ForEach-Object { "LOGERR $($_.Filename): $($_.Line)" }
foreach ($f in @($exe, $apk, "$p\build\Fase592\Windows\NocturneCovenant_591_preservado.exe", "$p\build\VisualContinuous\Windows\NocturneCovenant.exe", "$p\build\VisualContinuous\Android\NocturneCovenant.apk")) {
  $it = Get-Item $f -ErrorAction SilentlyContinue
  if ($it) { "ARQ $($it.Name) $($it.Length) " + (Get-FileHash $f -Algorithm SHA256).Hash } else { "ARQ AUSENTE $f" }
}
"discoGB: " + [math]::Round((Get-PSDrive C).Free/1GB,2)
