# Nocturne Covenant • entrega de 14/12/2026 (Etapa 5.4: Correções de Áudio/Trajetória, Materiais 2D e Preparação de Arte)

Entrega documentada em [ARTE_ANIMACOES_54.md](ARTE_ANIMACOES_54.md) e inventário em [manifesto.json](arte54/manifesto.json). Resumo objetivo:
- **Correções técnicas (`AudioManager.gd`, `CardDB.gd`, `BattleView.gd`, `hero_fade.gdshader`):** RNG privado `_sfx_rng` no áudio (semente `52052` determinística `[7, 3, 1, 0, 5]` com som ativo/mudo/ocupado), `CardDB.card_def()` sem mutação para sinopse do trio, encerramento sem avisos de `AudioStreamWAV`/`AudioStreamPlaybackWAV` (`10/10` execuções limpas de `rapido.gd` em `--verbose`), trajetória de descarte segura que evita PV/HUD, e mistura facial nítida em `hero_fade.gdshader`.
- **Materiais editados e hooks (`assets/ui/cards54/`, `CharacterExpressions.gd`):** `focus_border.png` (`672×1008`, `NinePatchRect` atrás de `cvb`), `foil_mask.png` (`672×1008`), e `deny_cost.png` (`128×128`) editados a partir de `card_frame.webp` com transparência real; conexão segura de `ego_rinne`, `cards54` e `motion/<id>/` com fallback para a arte anterior funcional (cota AI indisponível/esgotada em todos os provedores nesta sessão).
- **Validação pós-alteração (perfil isolado em `%TEMP%`):** `73/73` testes na fonte ([fonte.json](arte54/fonte.json)) e no EXE Windows ([windows.json](arte54/windows.json)), `29/29` cenários de reinício ([reinicios.json](arte54/reinicios.json)), `--quit-after 300` sem erros, 4 resoluções ([resolucoes/](arte54/resolucoes/)), 4 vídeos com áudio em [build/Arte54/videos/](../build/Arte54/videos/) e desempenho medido em [perf_54.json](arte54/perf_54.json) (`3,59 ms` / `p95 4,95 ms` em combate com foco; `4,69 ms` durante ações).
- **Builds locais em `build/Arte54/`** (`build/Refino53/` e anteriores preservados): [NocturneCovenant.exe](../build/Arte54/NocturneCovenant.exe) (`205.181.576` bytes, SHA-256 `91B88046B19AD17B058D4E5DFBDBC6A11CB0FE241C102CF5A2506497966EBD15`) e [NocturneCovenant.apk](../build/Arte54/NocturneCovenant.apk) (`123.674.492` bytes, SHA-256 `DF64795DB9DC43C417D35CD783EC7B9A1C2093460D63DC0CB17CEBA15D8A128E`, assinatura v2/v3 verificada em [apk.txt](arte54/apk.txt); sem aparelho Android no ADB).

---

# Nocturne Covenant • entrega de 14/12/2026 (Etapa 5.2: Animação das Cartas e dos Personagens)

Entrega documentada em detalhe em [ANIMACOES_CARTAS_PERSONAGENS.md](ANIMACOES_CARTAS_PERSONAGENS.md). Resumo objetivo:
- **Cartas (`BattleView.gd`):** reutilização de nós por UID (reflow suave sem piscar), compra a partir de `draw_gauge` com giro do verso oficial (`card_back.webp`), leque responsivo com repartição proporcional que elimina a sobreposição em `960×540`, guarda de hover anti-tremulação, recusa por PA insuficiente, mira para todas as categorias (ataque, AoE ramificado, defesa, suporte/neutra), voo em 3 fases (`prep -> flight -> discard/exhaust`), descarte agrupado no fim do turno e reembaralhamento visual.
- **Personagens e Formação (`BattleView.gd`, `SquadFormation.gd`):** atuação corporal própria para **Rinne**, **Sera**, **Vex** e **Kaelen** sem reiniciar `breath_phase`, reações diferenciadas para **Bloqueio**, **Perda real de PV** e **Estresse individual**, impacto inimigo isolado na arte (`tex`) preservando leitura de intenções/PV/Tenacidade, e **Movimento Reduzido** completo em combate e `SquadFormation`.
- **Isolamento e QA (`GameState.gd`, `SelfTestRunner.gd`):** `settings_path` isolado em `user://selftest_settings.json` durante `--self-test` (preservando `settings.json` real). Validação pós-alteração em perfil isolado: `64/64` testes na fonte ([fonte.json](animacoes/fonte.json)) e no EXE Windows ([windows.json](animacoes/windows.json)), `29/29` processos em [reinicios.json](animacoes/reinicios.json), `--quit-after 300` sem erros, 4 resoluções ([resolucoes/](animacoes/resolucoes/)), 4 vídeos reais em 60 FPS ([videos/](animacoes/videos/)) e medição sem VSync ([perf_before_uncapped.json](animacoes/perf_before_uncapped.json) vs [perf_after_uncapped.json](animacoes/perf_after_uncapped.json)).
- **Builds locais em `build/Animacoes/`** (`build/Elenco/` e anteriores preservados): [NocturneCovenant.exe](../build/Animacoes/NocturneCovenant.exe) (`207.048.952` bytes, SHA-256 `F1A589C0DB6681132A2BD02A76B166F6BB46D00481A981DCA24645815863355C`) e [NocturneCovenant.apk](../build/Animacoes/NocturneCovenant.apk) (`125.586.685` bytes, SHA-256 `3DEC2DD428B08ADBF45579095C0EB8C9D09A32752C5FDE4DD7630110E6792BEA`, assinatura v2/v3 verificada; sem aparelho Android no ADB).

---

# Nocturne Covenant • entrega de 14/12/2026 (Etapas 4–8: Elenco Vivo)

Entrega documentada em detalhe em [ELENCO_VIVO.md](ELENCO_VIVO.md). Resumo objetivo:
- **32 expressões faciais + 4 piscadas:** atlas 4 × 2 completos para **Kaelen**, **Sera**, **Vex** e **Rinne** ([painel_32_expressoes.png](elenco/painel_32_expressoes.png)) + [hero_blinks.png](../assets/portraits/hero_blinks.png).
- **Arquitetura centralizada e personagens vivos:** [CharacterExpressions.gd](../scripts/ui/CharacterExpressions.gd), [CharacterPresentation.gd](../scripts/ui/CharacterPresentation.gd), [hero_fade.gdshader](../assets/fx/hero_fade.gdshader) e [portrait_alive.gdshader](../assets/fx/portrait_alive.gdshader) integrados em Cidade, Praça, Formação e Combate, com opção persistente de **Movimento Reduzido** (`GameState.reduced_motion` e menu Opções).
- **Verificação pós-alteração (perfil isolado em `%TEMP%`):** `52/52` testes no projeto ([fonte.json](elenco/fonte.json)) e no EXE Windows ([windows.json](elenco/windows.json)), `29/29` processos (`150` checagens) em [reinicios.json](elenco/reinicios.json), `--quit-after 300` sem erros, telemetria em `75 FPS` sem aumento de nós órfãos, 4 resoluções e 3 vídeos `.mp4` reais em [docs/elenco/videos](elenco/videos).
- **Builds locais em `build/Elenco/`** (builds anteriores preservados): [NocturneCovenant.exe](../build/Elenco/NocturneCovenant.exe) (`206.929.944` bytes, SHA-256 `B5E8BB41F82B8032E9B5094C668C577D42C1D88FDA13F92FDA66C002512F6FA7`) e [NocturneCovenant.apk](../build/Elenco/NocturneCovenant.apk) (`125.549.821` bytes, SHA-256 `D0C7B539DB1BEFC3E4D341478364659D8BA9F599191B47AFD515803E80647252`, assinatura v2/v3 verificada; nenhum dispositivo Android conectado via ADB).

---

# Nocturne Covenant • entrega de 13/12/2026

Projeto em `C:/Users/King/Downloads/p1`, Godot 4.7.2, branch main. A base é `1170dbf`. As mudanças desta rodada estão na pasta de trabalho, sem commit. Consulte `git status -sb` e `git diff -- scripts` antes de editar. Os documentos ANALISE_NOCTURNE.md e PROMPT_MELHORIAS.md descrevem rodadas anteriores. Use este relatório como ponto de partida.

## O que mudou e como conferir

| Área | Implementação | Verificação sugerida |
|---|---|---|
| Mão e HUD | Em scripts/ui/BattleView.gd a largura acompanha o espaço útil. A mão cheia separa os botões e mostra nome, custo, dono e resumo de até dois efeitos. O foco abre uma carta de 250 px antes da escala. O contador continua visível após Quebra. | [Oito cartas em repouso](evidencias-1170dbf/finalbattle.png) e [foco em tela 20:9](evidencias-1170dbf/wide.png). Testar as pontas com mouse, setas e toque longo. A carta ampliada ainda cobre vizinhas temporariamente. |
| Ato 2 | Em combates comuns com dois inimigos, o segundo começa defendendo. O Soberano marca na segunda intenção do ciclo o aliado com mais Estresse. Empate favorece o primeiro na ordem do trio. A marca permanece no mesmo alvo. Quebrar a Tenacidade antes de resolver a intenção evita os 22 de Estresse base. Os 8 de dano continuam sujeitos ao escudo. | [Intenção do Soberano](evidencias-1170dbf/finalboss2.png). Testar com e sem Quebra, mitigação, Colapso e ação antecipada. O Arauto mantém o padrão anterior. |
| Praça | scripts/core/TownDB.gd acrescenta A moeda no degrau e O sino debaixo da água. As seis combinações têm uma cena cada. scripts/ui/TownScene.gd explica os limites do trio e melhora o contraste. GameState.resolve_pair_choice consolida vínculo, relações e uso da ação em uma gravação. | [Kaelen e Vex no ciclo 5](evidencias-1170dbf/city5.png). Conferir Rinne e Sera no ciclo 6 e o retorno à primeira dupla no ciclo 7. Campanhas antigas preservam a dupla já escolhida para o ciclo em curso. |
| Recuo e persistência | scripts/ui/RunScene.gd e scripts/core/GameState.gd distinguem cancelamento sem sala concluída de uma retirada posterior. O primeiro mantém ciclo, relações, Esperança, ações usadas e contador de incursões. Depois de uma sala aplica-se a regra anterior. Derrotas continuam encerrando o ciclo. O estado de entrada da sala agora guarda cópia profunda. | Tentar recuar no mapa inicial, durante o primeiro combate, após a primeira vitória e durante a transição de resultado. Reabrir o jogo após cada saída. |
| Áudio e testes | scripts/core/AudioManager.gd para as vozes e deixa o mixer processar por 400 ms reais ao encerrar QA. QaHarness.gd e SelfTestRunner.gd usam essa limpeza. O parser de save trata o JSON inválido sem gerar o erro genérico da engine. | A investigação com --verbose apontou AudioStreamWAV e AudioStreamPlaybackWAV. Cinco execuções repetidas de preview_iron passaram sem o aviso após o ajuste. Ainda vale medir sessões longas. |

## Evidência da rodada

- [Autoteste do projeto](evidencias-1170dbf/fonte.json) e [autoteste do EXE exportado](evidencias-1170dbf/windows.json) passaram em 32 de 32 etapas cada. Incluí hand_eight_spacing, six_pair_stories, retreat_progress, eclipse_counterplay e abyss_support. Na bandeja de 949 px, as oito cartas em repouso têm 94 px cada. O menu também rodou 300 frames em modo headless.
- [Reinícios reais](evidencias-1170dbf/reinicios.json) passaram em 29 de 29 processos, com 150 verificações. A única falha de gravação registrada nos logs finais é provocada por backup_promote_fail. Nenhum SCRIPT ERROR ou aviso ObjectDB nos logs finais dessa suíte.
- Builds locais em [Windows](../build/Verificacao-1170dbf/NocturneCovenant.exe) e [Android de depuração](../build/Verificacao-1170dbf/NocturneCovenant.apk). A pasta build é ignorada pelo Git. Os binários antigos continuam nas localizações anteriores. Exportei a partir de cópia limpa de assets, scripts, scenes, ícone e configurações, sem tools/shots. Comparei os hashes dos scripts com os da pasta de trabalho. A assinatura do APK arm64 foi validada com apksigner v2 e v3. Não havia aparelho no ADB.

| Arquivo | SHA-256 |
|---|---|
| EXE | `683C9DD695982B5CBC0193EF8E1CB316672B293EB9A10E4FE2ED50F995B4FA4D` |
| APK | `4DDCEBA576397F6FC62F751B628937F2C38EFBB961069079A40A3ED0DD350EFE` |

## Reprodução em PowerShell

Abra uma sessão nova na raiz do projeto. O driver de reinícios limpa o diretório de perfil recebido. Use sempre um caminho novo e descartável. Execute o bloco em processo separado para manter o APPDATA normal nas demais sessões.

```powershell
$g = "$env:LOCALAPPDATA/Programs/Godot/Godot_v4.7.2-stable_win64_console.exe"
$q = Join-Path $env:TEMP ("NCVerify_" + [guid]::NewGuid().ToString("N"))
New-Item -ItemType Directory -Path $q -ErrorAction Stop | Out-Null
$env:APPDATA = $q
& $g --headless --path . --self-test "$q/test.json"
& $g --headless --path . --quit-after 300
& $g --path . --qa-profile --hand8-qa --fixed-fps 60 --screenshot "battle:$q/hand.png"
& $g --path . --qa-profile --end-turns=1 --fixed-fps 60 --screenshot "boss2:$q/boss.png"
& ./tools/qa_restart.ps1 -ProfileDir "$q/restarts"
```

## Próxima rodada para o agente

1. Validar no Android real a área segura, o botão Voltar, a retomada após suspensão e a seleção de cartas vizinhas. Verificar também a leitura dos efeitos longos em 16:9 e 20:9. A imagem em 20:9 foi obtida no desktop.
2. Jogar os quatro trios até o Ato 2, com sementes iguais por trio. Registrar PV, turnos, reações, Colapsos e frequência de interrupção da marca. Avaliar se os 8 pontos de Tenacidade do Soberano permitem uma resposta realista. Os testes atuais comprovam a regra com Tenacidade preparada em 1. Não estabelecem a dificuldade de uma partida completa.
3. Medir se recuar sem avançar o ciclo incentiva reiniciar mapas até obter a rota desejada. Se necessário, manter a semente ao cancelar antes da primeira sala. Verificar também a escolha repetida da Praça após reiniciar e cobrir as três opções de cada dupla.
4. Testar a transição de foco entre cartas estreitas e a fidelidade dos resumos para ataques em área, múltiplos golpes e Estresse com mitigação. O resumo é abreviado. O foco mostra a descrição e a previsão detalhada. Registrar cortes com captura e ID da carta.
5. Planejar falas de retorno que usem fatos da expedição. Preservar compatibilidade com saves existentes e repetir os testes anteriores. Não publicar ou substituir os builds antigos sem instrução do usuário.
