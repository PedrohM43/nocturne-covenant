# PROGRESSO 517 — Fases 5.15.1 / 5.16 / 5.17
- 2026-12-16 10:09 Início da missão autônoma. Estrutura reorganizada, base 01 Atual/p1_MUSE_515, auditoria Revisao_515_Codex e Godot verificados somente leitura; destinos p1_MUSE_517 e NC_ASSETS_517 inexistentes; disco 32,58 GB livres; nenhum processo Godot/Nocturne rodando.
- LEIA-ME lido: 03 Original/p1 é junção para Downloads/p1; 13 junções ocultas em Downloads; não seguir junções.
- Auditoria 5.15 lida: resíduos Kaelen damage_mid_recoil (58,15,432x15) e damage_mid_return (17,16,478x15) alfa>80; qa515_one_battle executa 1 e exige 10; 5 warnings IDs reserva; P95 recalculado 24,02/24,11/26,89 ms, 46-48% >16,67ms sob carga variável.
- Comando PC: cria cópia enxuta 01 Atual/p1_MUSE_517 a partir de p1_MUSE_515 (robocopy /XJ excluindo .godot/build/.git/binários/vídeos) e estrutura 05 Artes/NC_ASSETS_517; não toca versões anteriores, junções nem saves.
- Cópia criada: 1407 arquivos, 95,4 MB; disco 32,49 GB livres.
- Comando PC: cria zip temporário de staging (scripts/docs 515/tools/artes de cartas e retratos) em Downloads para leitura/análise local; não altera o projeto.
- Auditoria alpha (ferramenta tools/alpha_audit517.py) em 188 arquivos de motion: resíduos Kaelen confirmados exatamente nas regiões da auditoria; demais componentes grandes são legítimos (armas/cabelo/partículas). Resíduos removidos localmente (componentes desconectados da faixa superior), originais preservados; validação visual pendente no contato antes/depois.
- Arte de personagens 5.17 delegada a 2 frentes de staging (Sera+Rinne, Kaelen+Vex; 14 quadros desenhados por herói = 56).
- Comando PC: executa Godot na base 5.15 (somente leitura do projeto, perfil isolado temporário) para capturas de referência visual antes de qualquer alteração.

## Arte e código locais (antes do upload)
- Classe B: 11 cartas × (7 camadas + 3 máscaras + loop 12q) geradas por separação local documentada (fundo reconstruído, atmosfera/glow/glint extraídos da energia saturada com limiar adaptativo, sujeito com máscara suave, loop warp temporal+partículas com continuidade); recomposição conferida visualmente (6 cartas). Originais PNG em originals517/cards/.
- Pilotos: 4 folhas de energia DESENHADAS geradas e inspecionadas (Sera chama 16q, Rinne escudo/beam 12q, Kaelen brasas 12q, Vex wisps 12q), fatiadas com alpha por luminância e posicionadas na origem de energia; substituem os loops procedurais 5.14 nos mesmos diretórios (flame/shield/ember/shadow_loop).
- Código: CardLayerProfile classe B (is_layered A+B, cfg individual, sinergia dupla origem), shader layer_count (slots vazios não amostrados), CardLayeredArt cache 192 + repouso 30 Hz, BattleView fx_canvas 30 Hz em repouso + cost_style guardado + transferência sinergia dupla origem + cenários QA 517, Sequence59 MID517 (56 quadros), CharacterPresentation olhar/recuperação, qa515_one_battle corrigido, warnings spare corrigidos, SelfTest +6 ref517 (total esperado 112), ferramentas qa517_battles (30+memória), qa517_interact, perf517 (CSV+JSON).
- Personagens: frente A (Sera+Rinne) entregou 28/28; frente B (Kaelen+Vex) em andamento.

## Upload do bundle (comando que altera o PC)
Vou enviar por SCP um zip com código/ferramentas/assets novos e expandi-lo somente dentro de `01 Atual\p1_MUSE_517` e `05 Artes\NC_ASSETS_517`, sem tocar outras pastas.
- Personagens: 56/56 quadros seq517 (Sera/Rinne 28 frente A; Kaelen 14 + Vex 10 frente B + 4 Vex gerados pelo coordenador após bloqueio da folha; defense_mid_close Vex/Kaelen substituídos por quadros novos de uma arma/empunhadura correta).
Vou importar o projeto 517 no Godot (perfil isolado) e rodar o autoteste completo, gravando logs na entrega.
Vou encerrar apenas o processo Godot do meu autoteste travado (parse error corrigido) e reexecutar.
Vou criar checkpoints recuperáveis 5.15.1 e 5.16 (código+manifests) em NC_ASSETS_517/checkpoints e rodar batalhas/interações/performance.
Vou rodar qa515_interact na base 5.15 (perfil isolado temporário) para comparar a falha de interação.
Vou rodar benchmark perf515/perf517 alternado 3x no mesmo cenário e salvar dados brutos na entrega.
Vou gravar os 30 vídeos nomeados com tools/record517.ps1 (Movie Maker 1280x720/60) na entrega.
Vou exportar EXE/APK com tools/export517.ps1, enviar docs/manifesto e verificar entrega/resoluções/disco.
Vou verificar EXE/APK/vídeos/resoluções, limpar temporários meus no PC e fechar a entrega.

## Conclusão
- Autoteste fonte 112/112; EXE all_passed=true (112 passos, log exe_verbose.log).
- Batalhas 30/30; benchmark P95 5.17 2,88–7,04 ms vs 5.15 3,53–7,42 ms; 30 vídeos H.264 1280x720/60; EXE 502.618.288 B; APK 420.986.367 B (META-INF assinado, sem aparelho físico); disco ~60 GB livres; versões anteriores/original/saves preservados.
