$p = "C:\Users\King\Downloads\Nocturne Covenant\01 Atual\p1_VISUAL_523"
$Godot = "C:\Users\King\AppData\Local\Programs\Godot\Godot_v4.7.2-stable_win64_console.exe"
$env:APPDATA = "$p\build\VisualContinuous\testes\profile523"; $env:LOCALAPPDATA = $env:APPDATA
$te = "$p\build\VisualContinuous\testes"
Add-Content -Path "$p\PROGRESSO_CONTINUO.md" -Encoding UTF8 -Value "- Comando no PC: marco pos-5.86 export Windows/Android + QA cidade/navegacao/expedicao + autoteste fonte e EXE, perfil isolado alto/sem reduzido conferido."
& powershell -NoProfile -ExecutionPolicy Bypass -File "$p\tools\export523.ps1"
foreach ($qa in @(@("qa_city521","cidade25"),@("qa_city522","navegacao29"),@("qa_expedition5211","expedicao12"))) {
  $out = "$te\marco587_$($qa[1]).json"
  & $Godot --path $p --resolution 1280x720 "res://tools/$($qa[0]).tscn" -- --qa-profile --out=$out *> "$te\marco587_$($qa[1]).log"
  if (Test-Path $out) { $j = Get-Content $out -Raw | ConvertFrom-Json; "QA $($qa[1]) exit=$LASTEXITCODE passed=$($j.passed)/$($j.total) all=$($j.all_passed) orphans=$($j.orphans)" } else { "QA $($qa[1]) exit=$LASTEXITCODE SEM_JSON" }
}
& $Godot --path $p --resolution 1280x720 -- "--self-test=$te\selftest587_fonte.json" *> "$te\selftest587_fonte.log"
"SELFTEST_FONTE exit=$LASTEXITCODE"
Select-String -Path "$te\selftest587_fonte.log" -Pattern '"all_passed":true' | Select-Object -First 1 | ForEach-Object { "FONTE all_passed=true" }
$exe = "$p\build\VisualContinuous\Windows\NocturneCovenant.exe"
$proc = Start-Process -FilePath $exe -ArgumentList "--","--self-test=$te\selftest587_exe.json" -Wait -PassThru
"SELFTEST_EXE exit=$($proc.ExitCode)"
Select-String -Path "$te\marco587_*.log","$te\selftest587_*.log" -Pattern "SCRIPT ERROR|Parse Error|ObjectDB" -ErrorAction SilentlyContinue | Select-Object -First 8 | ForEach-Object { "LOGERR $($_.Filename): $($_.Line)" }
$exeItem = Get-Item $exe; $apkItem = Get-Item "$p\build\VisualContinuous\Android\NocturneCovenant.apk" -ErrorAction SilentlyContinue
"EXE $($exeItem.Length) " + (Get-FileHash $exe -Algorithm SHA256).Hash
if ($apkItem) { "APK $($apkItem.Length) " + (Get-FileHash $apkItem.FullName -Algorithm SHA256).Hash }
"discoGB: " + [math]::Round((Get-PSDrive C).Free/1GB,2)



$glog = "$p\build\VisualContinuous\testes\profile523\Godot\app_userdata\Nocturne Covenant\logs\godot.log"
Select-String -Path $glog -Pattern '"all_passed":true' | Select-Object -Last 1 | ForEach-Object { "EXE godot.log all_passed=true linha=$($_.LineNumber)" }

