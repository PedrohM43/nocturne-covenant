# Handoff — Nocturne Covenant | Pós-Etapas 5.7 e 5.8 → Etapa 5.9 / Fase 6

**Data:** 15 de dezembro de 2026  
**Builds atuais (`build/Refinamento57/`):**
- Windows: `build/Refinamento57/Windows/NocturneCovenant.exe` (240,7 MB)
- Android (debug assinado v2/v3): `build/Refinamento57/Android/NocturneCovenant.apk` (165,2 MB)
- Backup pré-5.7/5.8: `build/Backup57/` (pasta `build/ProducaoVisual57/` preservada sem leitura/modificação)

## Estado validado
- **83 / 83** autotestes aprovados no projeto e no executável Windows.
- **29 / 29** cenários de reinício aprovados (`0` falhas).
- **10 / 10** combates rápidos com áudio encerrados com `0` vazamentos `ObjectDB`.
- **Desempenho (3× execuções, `1280×720`, RTX 3060):** média `5,98–6,10 ms`, P95 `7,84–8,84 ms` (< 16,67 ms), VRAM **`130 MB`** (-54 MB vs 5.6), `0` nós órfãos.
- **Iluminação e animações das cartas (5.7):** shader `assets/fx/card_art_grade.gdshader` com perfis adaptativos para as 38 artes, `veil` 2%, gradientes localizados 46%/62%, `desc_panel` 56%/72%, hover +15% com reflexo diagonal, compra com arco/giro/settle, exaustão vertical distinta e carta indisponível legível (`alpha 0.86 + desat 0.45`).
- **Personagens e impacto (5.8):** oscilação postural independente no idle, curvas individuais `ACTION_MOTION_CURVES` nos 4 heróis, hitstop visual localizado `_hitstop_t` (24–55 ms, 0 ms em Movimento Reduzido) e contrato extensível `register_action_sequence` documentado em `docs/CONTRATO_ASSETS_59.md`.

## Pendências conhecidas
1. **Android físico:** Ainda não testado em aparelho físico (`adb devices` vazio); validar toque longo, VRAM (`130 MB`) e fluidez em dispositivo real.
2. **Etapa 5.9:** Após auditoria das imagens produzidas em `build/ProducaoVisual57/`, registrar as novas sequências via `CharacterExpressions.register_action_sequence()` seguindo `docs/CONTRATO_ASSETS_59.md`.
3. **Fase 6 (Diálogos cinematográficos):** Pronta para iniciar quando a 5.9 for concluída.
