$base = "C:\Users\King\Downloads\Nocturne Covenant\01 Atual"
$p523 = "$base\p1_VISUAL_523"
$Godot = "C:\Users\King\AppData\Local\Programs\Godot\Godot_v4.7.2-stable_win64_console.exe"
$env:APPDATA = "$p523\build\VisualContinuous\testes\profile523"; $env:LOCALAPPDATA = $env:APPDATA
$perf = "$p523\build\VisualContinuous\performance"
$ext = @(Get-CimInstance Win32_Process | Where-Object { $_.Name -like "Godot*" -and $_.CommandLine -like "*Valdorne*" }).Count
Add-Content -Path "$p523\PROGRESSO_CONTINUO.md" -Encoding UTF8 -Value "- Comando no PC: benchmark 5.32 cidade via cena perf_city522.tscn em 523/522, 2 rodadas alternadas (carga VALDORNE=$ext)."
"CARGA_EXTERNA_VALDORNE=$ext"
foreach ($round in 1..2) {
  foreach ($pair in @(@("523", $p523), @("522", "$base\p1_CITY_522"))) {
    $tag = $pair[0]; $proj = $pair[1]
    $out = "$perf\bench532_cidade_${tag}_r$round.json"
    $csv = "$perf\bench532_cidade_${tag}_r$round.csv"
    & $Godot --path $proj --resolution 1280x720 "res://tools/perf_city522.tscn" -- --out=$out --csv=$csv --label=$tag *> "$perf\bench532_cidade_${tag}_r$round.log"
    "BENCH_CIDADE $tag r$round exit=$LASTEXITCODE json=" + (Test-Path $out)
    if (Test-Path $csv) { Get-Content $csv }
  }
}
Select-String -Path "$perf\bench532_cidade_*.log" -Pattern "SCRIPT ERROR|Parse Error|ObjectDB" | Select-Object -First 10 | ForEach-Object { "LOGERR $($_.Filename): $($_.Line)" }
