# Guia de Port para Android �?" Nocturne Covenant

O projeto **Nocturne Covenant** já foi estruturado em **Godot 4.7.2** pensando na transição direta de PC para Android:

## O que já está pronto no projeto
- **Renderizador compatível:** `gl_compatibility` configurado para desktop e mobile (`project.godot`).
- **Compressão mobile:** `textures/vram_compression/import_etc2_astc=true` habilitado.
- **Escala responsiva:** Viewport base `1280�-720` com `stretch/mode="canvas_items"` e `stretch/aspect="expand"`, adaptando-se automaticamente a telas 16:9, 19.5:9 e 20:9 de celulares.
- **Área segura:** `ThemeUI.apply_safe_area()` recorta a barra de HUD da Cidade e da Run (notch/barra de status) usando `DisplayServer.get_display_safe_area()`; o fundo continua em tela cheia. No desktop as margens ficam zero.
- **Entrada Touch-First:** Todas as interações (Town, Diálogos, Presentes, Mapa, Cartas, Alvos, Fogueira e Mercador) operam por clique/toque único (`emulate_mouse_from_touch=true`), sem dependência de botão direito ou hover obrigatório.
- **Alvos de toque:** botões de HUD, fechar e cancelar têm no mínimo 40 px de altura (topo da run, modais de baralho, ajuda, mercador e fogueira) para caber no dedo em tela de celular.
- **Leque de cartas:** em 20:9 as cartas das pontas são limitadas à borda inferior (`BattleView._update_fanned_cards`); validado com screenshot em 1280�-576.
- **Cidade em 20:9:** a lista de Ressonadores e a coluna direita (presentes/diálogo/deck) rolam dentro do painel. A grade de construções só rola quando o conteúdo não cabe; com altura sobrando, as cartas esticam e o rodapé de estado ("Bônus Ativos / Próximo Investimento / Farol") preenche a base. Validado em 1280�-576 e 1280�-720 nas 4 abas sem clipping.
- **Fundos, portraits e eventos em WebP:** `assets/backgrounds/*.webp`, `assets/portraits/*.webp` e `assets/events/*.webp` (q92), com masters PNG em `assets/_masters/` (fora do PCK via `.gdignore`). Cortou ~11,5 MB do repositório. Inimigos de 768�-768 continuam PNG.
- **Eventos ilustrados:** `EventView` monta painel de duas colunas (arte à esquerda, texto e escolhas à direita), com arte própria para 13 eventos, incluindo quatro exclusivos do Ato 2 (Trono Vazio, Maré que Pensa, Procissão de Sal e Farol Afogado).
- **Cartas ilustradas:** 33 cartas com arte própria do Muse em `assets/cards/*.webp` como fundo velado da carta, mais verso (`assets/ui/card_back.webp`) no descarte; selo redondo de custo e texto em painel para contraste. Arte também no modal de recompensa (painéis) e no Mercador da Névoa (miniatura).
- **Relíquias ilustradas:** 17 ícones em `assets/relics/*.webp`, no HUD da run (com ficha por toque) e no mercador.
- **Status ilustrados:** 8 ícones em `assets/status/*.webp` �?" escudo/estresse no HUD, energia no PA, chips de status, ícone de intenção e floaters.
- **Brasões:** `rift_crest` no mapa e na transição do Ato 2; `ego_seal` no cut-in de ego, que também ganhou nome do dono, linhas de velocidade e faixa mais escura.
- **Transição do Ato 2:** portal ilustrado (`assets/ui/act2_portal.webp`, 1600�-900) atrás do modal, com véu escuro de 30%.
- **Áudio:** 14 streams, incluindo `cutin` (sweep + acorde) e `relic_tap` (sino curto da ficha de relíquia).
- **Menu e hub:** `Continuar`, `Novo Jogo` (com confirmação), `Opções` (volume, velocidade de batalha, guia) e `Sair`. A Cidade-Farol é o ponto de passagem antes e depois de cada incursão; volume e velocidade ficam no save.
- **Mapa da Cidade:** overlay full-screen sobre `town_kurogane.webp` (arte própria, 2048�-1152, cinco construções separadas) com 5 hotspots clicáveis �?" Torre do Farol, Taverna das Cinzas, Praça dos Laços, Forja de Memórias e Jardim do Véu �?", nível e bônus em cada um, selo `!` pulsante quando há ação pendente, fade de 0,20 s na abertura e 0,14 s no fechamento, e botão "Iniciar Expedição".
- **Animações de combate:** impacto radial com atraso por golpe, cortes em ângulo variado, soco de escala no inimigo e shake a partir de 15 de dano; lascas coloridas pelo accent do personagem que atacou.

## Status do build

- **APK de depuração gerado:** `build/NocturneCovenant.apk` (assinado, ~59,94 MiB após recompressão dos assets e as três fontes OFL do tema medieval em `assets/fonts/`: Cinzel, EB Garamond e Pirata One).
- Pacote: `com.kurogane.nocturnecovenant` · minSdk 24 · targetSdk 36 · `arm64-v8a`.
- Ícone próprio aplicado: `assets/icon/icon_192.png` (legado), `icon_432_fg.png`/`icon_432_bg.png` (adaptativo). `project.godot` usa `icon.png` como ícone de janela.
- Preset `Android` já salvo em `export_presets.cfg`; comando de rebuild:
  `Godot_v4.7.2-stable_win64_console.exe --headless --path . --export-debug "Android" build/NocturneCovenant.apk`
- Sem aparelho conectado no `adb` até o momento: instalação em dispositivo real ainda não verificada.

## Passos para exportar o APK no Godot 4.7.2
1. No editor do Godot 4.7.2, abra **Editor �?' Manage Export Templates** e baixe os templates da versão `4.7.2.stable`.
2. Instale o **Android SDK** (Android Studio ou command-line tools) e o **OpenJDK 17**, informando os caminhos em **Editor Settings �?' Export �?' Android**.
3. Acesse **Project �?' Export �?' Add... �?' Android**:
   - **Architecture:** marque `arm64-v8a` (e opcionalmente `armeabi-v7a`).
   - **Orientation:** `Landscape`.
   - **Package Unique Name:** `com.kurogane.nocturnecovenant`.
4. Para aparelhos com *notch* / recorte de câmera, recomenda-se envolver as margens laterais do HUD em `DisplayServer.get_display_safe_area()` na fase de polimento mobile.
5. Clique em **Export Project** para gerar `.apk` (testes) ou `.aab` (Google Play).

