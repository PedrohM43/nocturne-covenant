$p = "C:\Users\King\Downloads\Nocturne Covenant\01 Atual\p1_VISUAL_523"
$Godot = "C:\Users\King\AppData\Local\Programs\Godot\Godot_v4.7.2-stable_win64_console.exe"
$env:APPDATA = "$p\build\VisualContinuous\testes\profile523"; $env:LOCALAPPDATA = $env:APPDATA
$te = "$p\build\VisualContinuous\testes"
Add-Content -Path "$p\PROGRESSO_CONTINUO.md" -Encoding UTF8 -Value "- Comando no PC: marco pos-5.33 export Windows/Android + QA cidade/navegacao/expedicao + autoteste EXE, perfil isolado."
& powershell -NoProfile -ExecutionPolicy Bypass -File "$p\tools\export523.ps1"
foreach ($qa in @(@("qa_city521","cidade25"),@("qa_city522","navegacao29"),@("qa_expedition5211","expedicao12"))) {
  $out = "$te\marco535_$($qa[1]).json"
  & $Godot --path $p --resolution 1280x720 "res://tools/$($qa[0]).tscn" -- --qa-profile --out=$out *> "$te\marco535_$($qa[1]).log"
  if (Test-Path $out) { $j = Get-Content $out -Raw | ConvertFrom-Json; "QA $($qa[1]) exit=$LASTEXITCODE passed=$($j.passed)/$($j.total) all=$($j.all_passed) orphans=$($j.orphans)" } else { "QA $($qa[1]) exit=$LASTEXITCODE SEM_JSON" }
}
$exe = "$p\build\VisualContinuous\Windows\NocturneCovenant.exe"
& $exe --headless --quit-after 200000 -- "--self-test=$te\selftest535_exe.json" *> "$te\selftest535_exe.log"
"SELFTEST_EXE exit=$LASTEXITCODE"
if (Test-Path "$te\selftest535_exe.json") { "EXE all_passed=" + ((Get-Content "$te\selftest535_exe.json" -Raw | ConvertFrom-Json).all_passed) }
Select-String -Path "$te\marco535_*.log","$te\selftest535_exe.log" -Pattern "SCRIPT ERROR|Parse Error|ObjectDB" | Select-Object -First 8 | ForEach-Object { "LOGERR $($_.Filename): $($_.Line)" }

