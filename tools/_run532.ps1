$p = "C:\Users\King\Downloads\Nocturne Covenant\01 Atual\p1_VISUAL_523"
$Godot = "C:\Users\King\AppData\Local\Programs\Godot\Godot_v4.7.2-stable_win64_console.exe"
$FF = "C:\Users\King\AppData\Local\Programs\Insights Capture V3\resources\app.asar.unpacked\resources\ffmpeg\bin\ffmpeg.exe"
$env:APPDATA = "$p\build\VisualContinuous\testes\profile523"; $env:LOCALAPPDATA = $env:APPDATA
$sc = "$p\build\VisualContinuous\screenshots"; $te = "$p\build\VisualContinuous\testes"; $perf = "$p\build\VisualContinuous\performance"
Add-Content -Path "$p\PROGRESSO_CONTINUO.md" -Encoding UTF8 -Value "- Comando no PC: captura antes 5.32, assa marcador do hotspot em textura (menos draw calls), captura depois, bench cidade e autoteste, perfil isolado."
& $Godot --path $p --resolution 1280x720 "res://tools/shot_city522.tscn" -- --outdir=$sc --tag=bench532_antes *> "$te\shot532_antes.log"
"SHOT_ANTES exit=$LASTEXITCODE"
python "$p\tools\_patch532.py"
"PATCH exit=$LASTEXITCODE"
& $Godot --path $p --resolution 1280x720 "res://tools/shot_city522.tscn" -- --outdir=$sc --tag=bench532_depois *> "$te\shot532_depois.log"
"SHOT_DEPOIS exit=$LASTEXITCODE"
& $FF -y -v error -i "$sc\bench532_antes_geral_1280x720.png" -i "$sc\bench532_depois_geral_1280x720.png" -filter_complex "[0:v]scale=640:360[a];[1:v]scale=640:360[b];[a][b]vstack" "$sc\_sheet_532_marcador.jpg"
"SHEET=" + (Test-Path "$sc\_sheet_532_marcador.jpg")
foreach ($round in 1..2) {
  $out = "$perf\bench532b_cidade_523_r$round.json"; $csv = "$perf\bench532b_cidade_523_r$round.csv"
  & $Godot --path $p --resolution 1280x720 "res://tools/perf_city522.tscn" -- --out=$out --csv=$csv --label=523b *> "$perf\bench532b_cidade_523_r$round.log"
  "BENCH532B r$round exit=$LASTEXITCODE"; if (Test-Path $csv) { Get-Content $csv }
}
& $Godot --headless --path $p --quit-after 200000 -- "--self-test=$te\selftest532.json" *> "$te\selftest532.log"
"SELFTEST exit=$LASTEXITCODE"; if (Test-Path "$te\selftest532.json") { (Get-Content "$te\selftest532.json" -Raw | ConvertFrom-Json) | Select-Object total,passed,all_passed | Format-List }
Select-String -Path "$te\shot532_depois.log","$te\selftest532.log" -Pattern "SCRIPT ERROR|Parse Error|ObjectDB" | Select-Object -First 8 | ForEach-Object { "LOGERR $($_.Filename): $($_.Line)" }
