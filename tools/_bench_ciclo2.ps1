$base = "C:\Users\King\Downloads\Nocturne Covenant\01 Atual"
$p523 = "$base\p1_VISUAL_523"
$Godot = "C:\Users\King\AppData\Local\Programs\Godot\Godot_v4.7.2-stable_win64_console.exe"
$env:APPDATA = "$p523\build\VisualContinuous\testes\profile523"; $env:LOCALAPPDATA = $env:APPDATA
Add-Content -Path "$p523\PROGRESSO_CONTINUO.md" -Encoding UTF8 -Value "- Comando no PC: benchmark combate qa59=perf em 523 e base 522 (execucao somente, perfil isolado), 2 rodadas alternadas."
foreach ($round in 1..2) {
  foreach ($pair in @(@("523", $p523), @("522", "$base\p1_CITY_522"))) {
    $tag = $pair[0]; $proj = $pair[1]
    $out = "$p523\build\VisualContinuous\performance\bench_combate_${tag}_r$round.json"
    & $Godot --path $proj --resolution 1280x720 --quit-after 3600 -- --qa59=perf "--qa59-out=$out" *> "$p523\build\VisualContinuous\performance\bench_combate_${tag}_r$round.log"
    "BENCH $tag r$round exit=$LASTEXITCODE json=" + (Test-Path $out)
    if (Test-Path $out) { Get-Content $out -Raw }
  }
}
