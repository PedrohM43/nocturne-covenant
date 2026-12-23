# CITY521 — Arquitetura da cidade de Véspera (Fase 5.21B)

Apresentação e navegação apenas: nenhuma regra de jogo, economia,
progressão, afinidade, recompensa ou condição de desbloqueio mudou.
`TownDB`/`GameState` seguem sendo a fonte das funções; a cidade nova
apresenta e navega para as abas existentes da `TownScene`.

## Módulos (`scripts/ui/city/`)
- `CityAssetRegistry` — 16 distritos (IDs compartilhados com a 5.21A),
  manifesto normalizado `assets/city/city_manifest.json`, hotspots
  `city_hotspots.json` (`center_uv`/`background_path` do Muse),
  fallback para backgrounds existentes quando um asset falta.
- `CityCameraController` — pan com inércia, zoom suave (roda/pinça),
  foco em distrito, retorno à visão geral; limites garantem que a vista
  nunca sai da ilustração. Movimento reduzido desliga inércia.
- `CityLayerManager` — céu/nuvens, panorama do manifesto (ou fallback),
  atmosfera, população, iluminação, hotspots, névoa frontal; aplica a
  transformação da câmera mantendo hotspots alinhados.
- `CityAtmosphere` — chama azul do Farol com feixe volumétrico e reflexo,
  janelas, lanternas, bandeiras, fumaça, água/barcos, névoa em planos,
  chuva; tudo desenhado em código, sem arte gerada nesta frente.
- `CityPopulation` — habitantes em ruas da geografia do mapa mestre
  (praça, escadarias, mercado, jardim), guardas/trabalhadores/grupos,
  escala por profundidade, sem sincronia, nunca sobre água/telhados.
- `CityHotspot`/`CityDistrict`/`CityLighting` — marcadores discretos por
  distrito (funcional ◆ / ambiental ◇), hover/foco/seleção, tooltip,
  alerta, brilho localizado; sem botões retangulares sobre a cidade.
- `CityInteriorView` — interior por distrito com fundo do Muse quando
  publicado (fallback tingido), descrição, estado, retratos e botão de
  entrada apenas onde há função real; voltar restaura a câmera.
- `CityTransition` — véu escuro entre mapa e interior; quase instantâneo
  em movimento reduzido.
- `CityQualityManager` — Alto/Médio/Baixo/Reduzido (partículas,
  população, névoa, chuva, reflexos, parallax, inércia), persistido em
  `settings.json` (`city_quality`) e no save como campo aditivo.
- `CityView` — montagem, barra superior (ciclo, Cinzas, Esperança do
  Farol, presentes), lista discreta de distritos, entrada de teclado
  (setas/WASD, +/-, Home, Esc), toque/arraste/pinça, CTA de expedição.

## Distritos e funções reais
Funcionais: `beacon_tower`/`memory_forge` → Construir; `ash_tavern`/
`veil_garden` → Personagens (conversas, encontros, presentes, potencial);
`plaza_bonds` → Praça (pares/vínculos); `city_walls` → Expedição
(formação do trio e início). Ambientais (descrição, sem botão falso):
catedral, arquivo, conselho, enfermaria, mercado, museu, cais baixo,
cisterna, cais do ferro, quarto do vigia.

## Áudio
`AudioManager` ganhou um player dedicado de ambiente da cidade com
crossfade entre mar/vento/chuva/forja/taverna/cidade, sintetizados como
o restante do áudio do jogo (sem arquivos externos), respeitando
mute/volume e sem reprodução simultânea descontrolada.

## Nomenclatura
Textos visíveis da cidade usam **Véspera** (mundo Orvela, título
Nocturne Covenant, Vespera "Vex" Kurosawa inalterada). IDs, caminhos,
chaves e saves preservados; diálogos/história e nome de carta não foram
alterados por substituição global.
