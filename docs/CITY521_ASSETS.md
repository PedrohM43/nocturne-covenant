# CITY521 — Assets e integração (5.21A → 5.21B)

Fonte: `05 Artes/NC_ASSETS_521` (originais do Muse, nunca modificados).
Ferramenta idempotente: `tools/city521_import_assets.ps1` — valida
(integridade/dimensões/transparência), copia o necessário para
`assets/city/`, otimiza PNGs grandes de mestre/camadas para WebP
2560×1440 na cópia, gera `city_manifest.json` normalizado +
`city_import_report.json` e copia `city_hotspots.json`. Rodar de novo
só atualiza o que mudou (hash SHA-256).

## Estado na entrega desta frente
- Integrado e validado: mapa mestre (Conceito B "Cidade das Pontes",
  variante clean), camadas 00–16 com parallax por profundidade
  (máscaras/bandas fora da pilha visual), interiores dos 16 distritos,
  15 transições, hotspots dos 16 distritos (`center_uv`/`polygon_uv`).
  Total consumido no jogo: 49 arquivos validados, 0 inválidos.
- Conceitos/referências/previews/originais e variantes pesadas do
  mestre (master/lit/preview) não entram no jogo.
- Disponível no Muse mas NÃO consumido em jogo nesta entrega:
  ambiente animado (06), população desenhada (07), arquitetura (08),
  UI ornamental (09), iluminação (10), clima (11) e detalhes de
  distrito (04) — a cidade viva/população/UI seguem desenhadas em
  código; o importador não copia esses conjuntos para não inflar o
  pacote. Integrá-los é trabalho de uma próxima rodada.
- Rejeitado/inválido: nenhum asset consumido; arquivos 0 bytes em
  transferência foram detectados pelo importador e depois completados
  pelo Muse.

## Refresh dos 4 interiores editados (2026-12-16, aprovado por Pedro)
- Atualizados somente veil_garden (placas tombadas), watcher_room e
  memory_forge (torre removida das vistas) e ash_tavern (mesa afastada),
  a partir dos originais editados da 5.21A, via importador idempotente.
- Consumidos WebP 1920x1080: veil_garden 745660 B SHA-256
  11947454B036E82D4A04B0EBFBCB3D1E3BADF087301904C36EA10CEE1329C177;
  watcher_room 499158 B DA10A370971060D4649D662F8B29A7F7795F888075901C6E5A137125A9AC4E7F;
  memory_forge 570546 B DA78B9349ADE41B53D5C4408B77A67600F6A39D969141AB9576334CEDD61C0F2;
  ash_tavern 618598 B C51C415EDDB952E8E3A043BC109DC1C65A7D615BF9D4D2B6E507D5432E78F061.
- Por hash, nenhum outro asset consumido mudou. Conjuntos 06/07/08/09/
  10/11/04 seguem disponíveis e não consumidos (próxima rodada).
