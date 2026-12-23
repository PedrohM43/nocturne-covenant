$p = "C:\Users\King\Downloads\Nocturne Covenant\01 Atual\p1_VISUAL_523"
$j = Get-Content "$p\build\VisualContinuous\testes\selftest_ciclo2.json" -Raw | ConvertFrom-Json
"SELFTEST all_passed=$($j.all_passed) steps=$($j.steps.Count)"
$lines = @(
"- Sinergia premium validada em video depois_524_cartas (720p real, folha inspecionada, sem regressao; mao legivel).",
"- Autoteste fonte apos 5.24: $($j.steps.Count) etapas, all_passed=$($j.all_passed).",
"- Proximo ciclo: 5.25 personagens (respiracao/piscadas/movimento secundario articulado; registrar poses faltantes) e depois 5.26 EGO/sinergias em ativacao."
)
foreach ($l in $lines) { Add-Content -Path "$p\PROGRESSO_CONTINUO.md" -Encoding UTF8 -Value $l }
$status = @"
# STATUS ATUAL - Desenvolvimento Visual Continuo (5.23+)

- Fase atual: 5.24 cartas (auditoria + sinergia premium) concluida; proxima 5.25 personagens
- Desenvolvimento: ``01 Atual/p1_VISUAL_523``; base ``p1_CITY_522`` preservada
- Concluido: CombatVFX523 identidade + charge + projectile sincronizado; marcadores Vespara; menu vivo; 1080p real via override (probe); auditoria 38 artes (listas DARK/BRIGHT conferem); sinergias com borda dourada e living reforcado
- Testes: autoteste 126/126 fonte E EXE (ciclo 2), fonte revalidado apos 5.24; QA cidade 25/25, navegacao 29/29, expedicao 12/12 (ciclo 1)
- Benchmark combate vs 5.22: avg +~0,4 ms, P95 8,0 vs 6,9 ms (indicativo), orfaos 0
- Checkpoint: git local + export Windows/APK ciclo 2 em build/VisualContinuous (hashes no PROGRESSO_CONTINUO.md); export pos-5.24 pendente no proximo marco
- Bug P0: layout de combate nao escala em viewport 1920x1080 (expand) - 5.30/5.32
- Proxima acao: 5.25 personagens, 5.26 EGO/sinergias, seguindo o roteiro sem parar
- Atualizado: 2026-12-17
"@
[IO.File]::WriteAllText("$p\STATUS_ATUAL.md", $status, [Text.UTF8Encoding]::new($false))
Add-Content -Path "$p\CHANGELOG_VISUAL.md" -Encoding UTF8 -Value "- 5.24: auditoria de luminancia das 38 artes; sinergias premium na mao (borda dourada, living 0.38)."
Push-Location $p
git add -A -- scripts PROGRESSO_CONTINUO.md STATUS_ATUAL.md CHANGELOG_VISUAL.md
git -c user.name="Muse" -c user.email="muse@local" commit -m "checkpoint 5.24 auditoria cartas + sinergia premium" | Select-Object -Last 2
git log --oneline -4
git status --porcelain | Select-Object -First 10
Pop-Location
"DISCO_GB=" + [math]::Round((Get-PSDrive C).Free/1GB,2)
