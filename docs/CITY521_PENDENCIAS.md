# CITY521 — Pendências e limitações reais

## Assets do Muse disponíveis mas não consumidos
- Ambiente animado (06), população desenhada (07), arquitetura (08),
  UI ornamental/ícones (09), iluminação (10), clima (11) e detalhes
  de distrito (04) foram publicados pela 5.21A, mas esta entrega os
  mantém fora do pacote: cidade viva, população e UI seguem em código.
  Integrá-los (substituindo os desenhos em código) é a próxima rodada;
  por isso a integração de assets é declarada parcial, não final.

## Parcial / conhecido
- Parallax das camadas é proporcional e discreto (0,35×); hotspots
  permanecem alinhados na profundidade 1.
- Placas de Quarto do Vigia e Torre do Farol ficam próximas na vista
  geral (centros do manifesto a 0,025 de distância vertical).
- Draw calls do mapa ~760–815 (atmosfera desenhada em código); FPS
  medido confortável, mas é o primeiro lugar a otimizar se necessário.
- Benchmark sem ferramenta equivalente na 5.19 (não modificada para
  medir); comparação é por segmentos absolutos da 5.21 + execução da
  5.19 entre rodadas, com carga externa possível.
- Android físico/toque real não validados; pinça validada por simulação
  de fator de distância e QA de câmera.
- Textos de diálogo/história e nome de carta com "Kurogane" foram
  preservados de propósito (nomenclatura da cidade é Véspera; conteúdo
  narrativo não é alterado nesta fase).

## Refresh de interiores (2026-12-16)
- Os 4 interiores editados da 5.21A já estão na cópia e nos builds
  reexportados. Os vídeos 10_taverna, 11_forja, 12_jardim,
  16_interacao e 22_demonstracao_final foram gravados antes da edição
  e mostram as versões anteriores desses interiores; regravar só se
  Pedro pedir. A integração dos conjuntos restantes continua pendente.
