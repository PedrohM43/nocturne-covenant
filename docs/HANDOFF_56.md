# Handoff — Nocturne Covenant | Pós-Etapa 5.6 → Fase 6

**Data:** 15 de dezembro de 2026  
**Estado atual:** Etapa 5.6 concluída e validada (`78/78` autotestes em projeto e Windows `.exe`, `29/29` reinícios, `0/10` leaks de áudio, APK v2/v3 verificado).  
**Backup pré-5.6:** `build/Backup56/`  
**Builds mais recentes:**
- `build/Refinamento56/Windows/NocturneCovenant.exe`
- `build/Refinamento56/Android/NocturneCovenant.apk`

## O que ficou resolvido na 5.6
1. **Sera em repouso:** `CharacterPresentation` agora preserva `restore_cloak = true` exclusivamente em `_torso_mat` (`Layer_torso`), restaurando o manto e vestido contínuos da personagem sem duplicar o rosto.
2. **Supremas legíveis e cinematográficas:** `cutin_canvas` foi separado acima de `sheet_canvas` e `fly_canvas`; o cut-in dura `0.72s` com escurecimento controlado do palco e as folhas `ego_*` entram após `0.52s`, eliminando a sobreposição da cúpula dourada sobre *"Bastião Eterno de Kurogane"*.
3. **Desempenho e higiene:** Zero chamadas a `ResourceLoader.exists()` por quadro nos rigs/poses, eliminação de `_layout_and_animate_rig()` duplicado por quadro e `queue_redraw()` condicionado a estado ativo. P95 estável em **6,85–7,24 ms** nas 3 execuções em `1280×720` (RTX 3060).
4. **Testes:** `ref56_sera_restore_cloak_active` e `ref56_cutin_above_sheet_and_separated` adicionados ao `SelfTestRunner.gd`.

## Atenções para o próximo agente (Fase 6 — Diálogos cinematográficos)
- **Preservar compatibilidade:** Não alterar regras de combate, saves, custos, RNG ou `AudioManager._sfx_rng`.
- **Reaproveitar `CharacterPresentation`:** Para bustos animados em diálogos, instanciar `CharacterPresentation` em `mode == "stage"` aproveitando automaticamente o rig de 7 camadas, `restore_cloak` da Sera, expressões, piscadas e Movimento Reduzido.
- **Android físico:** Ainda não houve validação em aparelho físico (`adb devices` vazio); priorizar teste de toque longo e VRAM em dispositivo real quando disponível.
- **Se precisar reduzir VRAM (< 150 MB):** Aplicar `compress/mode=2` às folhas legadas em `assets/fx/` que ainda estiverem em `compress/mode=0`.
