$p = "C:\Users\King\Downloads\Nocturne Covenant\01 Atual\p1_VISUAL_523"
$env:APPDATA = "$p\build\VisualContinuous\testes\profile523"; $env:LOCALAPPDATA = $env:APPDATA
$out = "$p\build\VisualContinuous\testes\selftest_exe_ciclo2.json"
$proc = Start-Process -FilePath "$p\build\VisualContinuous\Windows\NocturneCovenant.exe" -ArgumentList "--","--self-test=$out" -Wait -PassThru
"SELFTEST_EXE exit=$($proc.ExitCode) json=" + (Test-Path $out)
if (Test-Path $out) { $j = Get-Content $out -Raw | ConvertFrom-Json; "all_passed=$($j.all_passed) steps=$($j.steps.Count)" }
$log = Get-ChildItem "$p\build\VisualContinuous\testes\profile523\Godot\app_userdata\Nocturne Covenant\logs" -File | Sort-Object LastWriteTime -Descending | Select-Object -First 1
if ($log) { "LOG $($log.Name)"; Get-Content $log.FullName -Tail 8 }
