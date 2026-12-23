# Fase 5.15 — Assets: inventário e integração

## Inventário dos 124 recursos da 5.14 (classificação)
- 48 camadas/máscaras (12/piloto): na 5.14, 40 camadas visuais usadas
  parcialmente (screen sem efeito real, multiply escurecendo) e 12 máscaras
  (luz/emissão/depth) apenas declaradas. Na 5.15: TODAS efetivamente usadas
  pelo compositor; nenhuma duplicada; inadequadas corrigidas: shadow_veil da
  Vex (reposicionado), fumaças screen escuras (blend real), runas/energia em
  alpha (screen/emission). Nenhuma precisou regeneração completa.
- 52 quadros de loop (Sera 16, demais 12): usados, fases independentes por
  camada/carta; continuidade verificada nos vídeos de cursor parado.
- 24 componentes de energia (6/herói): na 5.14 só core/trail/ring
  referenciados; na 5.15 os 24 usados (burst/fragment/dissipation incluídos).
- Total reutilizado e integrado: 124/124.

## Novos na 5.15 (gerados/extraídos, inspecionados e integrados)
- 32 quadros intermediários de personagem desenhados (8/herói), PNG originais
  em NC_ASSETS_515/characters, WebP no projeto em seq515/.
- 2 camadas complementares extraídas da arte hi original (processamento
  local documentado, não geração): 13_dagger_glint (Vex) e 13_blade_glint
  (Kaelen), originais em NC_ASSETS_515/cards.
- 1 shader novo (card_living515).
Gerado ≠ integrado: só contam os itens acima, confirmados em uso no jogo
(autoteste ref515 + capturas/vídeos).
