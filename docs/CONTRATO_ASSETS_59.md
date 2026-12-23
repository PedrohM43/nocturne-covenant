# Contrato de Integração de Novos Assets — Etapa 5.9

**Objetivo:** Permitir que o próximo agente integre com segurança os novos quadros produzidos em `build/ProducaoVisual57/` (após auditoria visual) **sem reescrever** `CharacterPresentation.gd` ou `BattleView.gd`, mantendo fallback automático para as 5 poses existentes e para o rig de 7 camadas.

---

## 1. Estrutura esperada dos arquivos (quando aprovados)

Destino sugerido sob `assets/portraits/motion/<id>/seq/<seq_name>/` (somente após aprovação visual; nunca exportar mestres ou scripts):
- `<id>`: `rinne`, `sera`, `vex`, `kaelen`
- `<seq_name>`: `attack`, `aoe`, `defense`, `support`, `hp_loss`, `block`, `ego`, `cast`, `exhaust`, `victory`, `defeat`
- Quadros RGBA PNG com o mesmo enquadramento-base (`600×804` Rinne; `600×800` demais) e importação com `compress/mode=2` + `mipmaps/generate=true`.

---

## 2. API orientada por dados já implementada (`CharacterExpressions.gd`)

```gdscript
CharacterExpressions.register_action_sequence("rinne", "defense", {
    "return_to_state": "rest", # "rest" ou "focus"
    "frames": [
        {
            "name": "def_01_brace",
            "path": "res://assets/portraits/motion/rinne/seq/defense/01.png",
            "dur": 0.08,              # duracao individual em segundos (1x)
            "offset": Vector2(-2, 1), # deslocamento no espaco da arte (600x804)
            "scale": 1.00,            # escala individual do quadro
            "pivot": Vector2(0.5, 0.72), # pivo normalizado (0..1)
            "contact": false,         # true no quadro de impacto/ativacao
        },
        {
            "name": "def_02_hold",
            "path": "res://assets/portraits/motion/rinne/seq/defense/02.png",
            "dur": 0.16,
            "offset": Vector2(4, -2),
            "scale": 1.02,
            "pivot": Vector2(0.5, 0.72),
            "contact": true,
        },
    ]
})
```

### Garantias do contrato
1. **Carregamento sob demanda e cache:** `CharacterExpressions.resolve_sequence_frame(cid, seq_name, elapsed_sec)` usa `load_tex_safe()` (cacheado em `_tex_cache` e limpo em `BattleView._exit_tree()`). **Não pré-carregar todos os quadros futuros simultaneamente.**
2. **Fallback automático:** Se a sequência não estiver registrada, se algum arquivo `path` não existir no disco ou se `is_simulated_missing(cid)` estiver ativo, `resolve_sequence_frame()` devolve `{}` e `CharacterPresentation` usa automaticamente as 5 poses existentes (`01_prepare..05_recover`) ou o rig articulado de 7 camadas.
3. **Sem rostos duplicados:** Ao exibir um quadro de sequência em `_action_rect`, `_rig_root` é ocultado e o material de `_action_rect` mantém `has_face_atlas = false` e `restore_cloak = false`.
4. **Movimento Reduzido:** Sequências customizadas são automaticamente ignoradas quando `GameState.reduced_motion == true`, preservando a pose estável e as expressões faciais.
5. **Regras de combate:** `BattleView.play_card()` continua sendo a única fonte de resolução lógica; quadros com `"contact": true` servem exclusivamente para sincronização visual.
