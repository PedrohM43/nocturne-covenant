$p = "C:\Users\King\Downloads\Nocturne Covenant\01 Atual\p1_VISUAL_523"
# Extrai SELFTEST RESULT do log do EXE para JSON de evidencia
$log = "$p\build\VisualContinuous\testes\profile523\Godot\app_userdata\Nocturne Covenant\logs\godot.log"
$line = Select-String -Path $log -Pattern "SELFTEST RESULT: " | Select-Object -Last 1
if ($line) {
  $json = $line.Line.Substring($line.Line.IndexOf("SELFTEST RESULT: ") + 17)
  [IO.File]::WriteAllText("$p\build\VisualContinuous\testes\selftest_exe_ciclo2.json", $json)
  $j = $json | ConvertFrom-Json
  "EXE_JSON all_passed=$($j.all_passed) steps=$($j.steps.Count)"
}
$prog = @(
"- Charge/projectile validados em video depois_ciclo2_ataques (720p real) + folha densa: antecipacao no heroi, projetil chegando no contato, impacto sincronizado; sem SCRIPT ERROR. Perfil qa_settings: alto, reduced_motion=false, speed=1.0.",
"- Autoteste fonte 126/126 all_passed (selftest_ciclo2.json).",
"- Gravacao: viewport do projeto e 1280x720 (canvas_items/expand); --resolution nao muda o Movie Maker. 1080p REAL provado via override.cfg temporario de viewport 1920x1080 (probe mjpeg 1920x1080/60; record_battle523.ps1 -FullHD). Porem em viewport 1920x1080 o layout de combate NAO escala (personagens pequenos, mao cortada) - bug registrado; evidencias de combate seguem 720p reais declaradas ate correcao de escala (5.30/5.32).",
"- Benchmark combate qa59=perf 2 rodadas alternadas (brutos em performance/bench_combate_*): 523 avg 5,58/5,31 ms P95 8,17/8,01; 522 avg 5,09/5,00 P95 6,77/6,96; orfaos 0. Cenario nao identico entre versoes (poses/ordem diferem) - comparacao indicativa, custo ~+0,4 ms avg, P95 bem abaixo de 16,7 ms.",
"- Export checkpoint ciclo 2: EXE 876.238.616 B SHA-256 37B12334...08F40; APK 794.312.124 B SHA-256 21EB8425...0AB; disco 83,23 GB.",
"- Autoteste no EXE exportado: 126/126 all_passed (SELFTEST RESULT no log; JSON extraido para testes/selftest_exe_ciclo2.json; EXE nao grava o arquivo no caminho absoluto, so imprime).",
"- Proximo: auditoria de cartas 5.24 (33 jogaveis + reserva, legibilidade/iluminacao) e implementacao premium."
)
foreach ($l in $prog) { Add-Content -Path "$p\PROGRESSO_CONTINUO.md" -Encoding UTF8 -Value $l }
$status = @"
# STATUS ATUAL - Desenvolvimento Visual Continuo (5.23+)

- Fase atual: 5.23 ciclo 2 concluido; iniciando 5.24 (cartas)
- Desenvolvimento: ``01 Atual/p1_VISUAL_523``; base ``p1_CITY_522`` preservada
- Concluido: CombatVFX523 identidade + charge (antecipacao) + projectile com cauda sincronizado ao contato; marcadores de Vespara; menu vivo; gravacao 1080p real via override temporario (probe)
- Testes: autoteste 126/126 fonte E EXE, QA cidade 25/25, navegacao 29/29, expedicao 12/12
- Benchmark combate vs 5.22: avg +~0,4 ms, P95 8,0 vs 6,9 ms (indicativo, cenario nao identico), orfaos 0
- Checkpoint: git local + export Windows/APK em build/VisualContinuous (hashes no PROGRESSO_CONTINUO.md)
- Bug P0 registrado: layout de combate nao escala em viewport 1920x1080 (expand) - corrigir em 5.30/5.32 com regressao completa
- Proxima acao: auditoria das 33 cartas + reserva (legibilidade/iluminacao historica) e implementacao premium 5.24
- Atualizado: 2026-12-17
"@
[IO.File]::WriteAllText("$p\STATUS_ATUAL.md", $status, [Text.UTF8Encoding]::new($false))
Add-Content -Path "$p\BUGS_CONHECIDOS.md" -Encoding UTF8 -Value "- P0 layout: em viewport maior que 1280x720 (stretch canvas_items/expand, ex. janela 1920x1080) o combate nao escala: personagens pequenos no canto, mao cortada (evidencia screenshots/_sheet_depois_ciclo2_ataques_1080p.jpg). Cidade trata via cover; combate/menus precisam de escala propria (5.30/5.32) sem regredir o ultrawide da cidade."
Add-Content -Path "$p\CHANGELOG_VISUAL.md" -Encoding UTF8 -Value "- 5.23 ciclo 2: charge de antecipacao + projetil com cauda por identidade sincronizados ao contato; record -FullHD 1080p real; autoteste EXE 126/126; benchmark combate vs 5.22."
Push-Location $p
git add -A -- scripts tools/record_battle523.ps1 PROGRESSO_CONTINUO.md STATUS_ATUAL.md BUGS_CONHECIDOS.md CHANGELOG_VISUAL.md BACKLOG_VISUAL.md ASSETS_NECESSARIOS.md PROXIMOS_PASSOS.md HANDOFF.md
git -c user.name="Muse" -c user.email="muse@local" commit -m "checkpoint 5.23 ciclo2 charge/projectile + 1080p + autoteste EXE" | Select-Object -Last 2
git log --oneline -3
Pop-Location
