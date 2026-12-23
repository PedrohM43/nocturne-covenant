# NOCTURNE COVENANT — Fase 5.9 | Assets (Muse)

## Inventário e destino

178 assets da `build/ProducaoVisual57/` integrados, **nenhum rejeitado**,
representados por 136 arquivos WebP (qualidade 95) no projeto. Originais da
`ProducaoVisual57` preservados; nenhuma imagem nova gerada. O jogo não carrega
assets da pasta `build` em runtime.

| Grupo | Qtd. | Destino na cópia | Formato |
|---|---|---|---|
| Quadros de personagem (attack 20, damage 12, defense 12, cast 16, ultimate 16, exhaustion 8, victory 12, defeat 12) | 108 | `assets/portraits/motion/<cid>/seq/<categoria>/<quadro>.webp` | WebP RGBA 600×804 (Rinne) / 600×800 |
| Molduras de carta (neutral, rinne, kaelen, sera, vex, ultimate) | 6 | `assets/ui/cards59/frame_<dono>.webp` | WebP RGBA, interior transparente |
| Overlays (foil_gold/crimson/spectral/violet/shadow, edge_glow, magic_reflection, selection_glow) | 8 | `assets/ui/cards59/overlay_<nome>.webp` | WebP RGBA aditivo |
| Partículas (crimson_ember, spectral_shard, violet_mote, shadow_fragment, magic_dust, ash_fragment, light_streak, gold_spark) | 8 | `assets/fx/cards59/particles/<nome>.webp` | WebP RGBA |
| Efeitos de carta (manifest, activation, disintegrate, exhaust, rare_reveal, combo) × 8 quadros | 48 | `assets/fx/cards59/card_<efeito>_sheet.webp` | Spritesheet WebP 4096×512 (8×512) |
| **Total** | **178** | 136 arquivos | |

## Tratamento técnico (somente nas cópias integradas)

- Despill de verde residual (chroma original), limpeza de bordas/alpha.
- Alinhamento medido por quadro (bbox + centro de massa) com offsets
  amortecidos/suavizados; ver `build/Muse59/relatorios/alinhamento_seq59.json`.
- Conversão PNG→WebP q95 e spritesheets para os efeitos de carta.
- Importação Godot com compressão VRAM (BPTC/ASTC, `compress/mode=2`) +
  mipmaps nos 136 `.import` (sem isso a VRAM inflaria); padrão registrado em
  `project.godot` (`importer_defaults`).
- Carregamento sob demanda com cache LRU (quadros de sequência, teto 56;
  texturas de carta em cache por caminho); sem pré-carga em massa.

## Rastreabilidade

Tabela completa origem → destino → estado de cada um dos 178 assets em
`build/Muse59/relatorios/rastreabilidade_178.csv`. Verificação automatizada
no autoteste `ref59_assets_178_present` (personagens 108/108, cartas 70/70).

## Ressalvas conhecidas (do manifesto/PENDENCIAS e da integração)

- Escala relativa normalizada por quadro: conferir em palco (validado nas
  folhas de contato dos vídeos QA59; sem saltos evidentes).
- Sera: poses de vitória (settle) e derrota (weaken) próximas entre si;
  resíduo verde em véu/renda tratado por despill.
- Vex: derrota (down) lê mais como exaustão sentada — mantida como estado
  final coerente, sem redesenho (geração proibida nesta etapa).
- Efeitos de carta derivam de uma arte-ápice por efeito; reprodução muito
  lenta pode revelar a mesma estrutura interna. Durações curtas (0,36–0,55 s)
  mitigam.
- Kaelen: CAST dispara organicamente com a Postura Fria (efeito ativo);
  DEFENSE dele vem da reação de bloqueio.
