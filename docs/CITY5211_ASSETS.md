# CITY5211 — Assets consumidos (uso efetivo)

Importador `tools/city521_import_assets.ps1`: valida SHA-256 de origem
contra o manifesto do Muse (448), registra origem e saída separadamente
(hash, dimensões, bytes), valida o convertido e é idempotente
(run2: COPIED=0 CONVERTED=0 SKIPPED=267 REMOVED=0 INVALID=0).
Total consumido: 267 arquivos, ~40,9 MB de saída.

| Conjunto | Qtd | Onde aparece |
|---|---|---|
| 02 mestre limpo | 1 | panorama base |
| 03 camadas 00–11 | 12 | parallax por profundidade |
| 05 interiores | 16 | fundo de cada distrito (4 revisados conferem com o manifesto atual) |
| 06 ambiente | 120 | chama/facho do Farol, fumaça, lanternas, bandeiras, água, barcos, brilho de janelas, névoa, nuvens, brasas/faíscas da forja, pássaros, poeira da praça, respingos |
| 07 população | 56 | mercador/guarda/carregador/mensageiro caminhando, conversa, pescador, idle |
| 09 UI | 27 | 16 ícones de distrito, placa de rótulo, anel de seleção, bússola, linha decorativa do interior, marcadores/molduras |
| 10 iluminação | 5 | brilho do Farol, calor/emissão da cidade, gradiente frio |
| 11 clima | 16 | bancos de névoa, nuvem, chuva desenhada (12q), tile de chuva |
| 12 transições | 14 | véu de névoa (12q) + fade azul + vinheta |

Fora do pacote (sem uso, removidos/não copiados): máscaras 12–16,
transição íris, folhas *_sheet, arquétipos, arquitetura/detalhes de
distrito (recortes do mestre), conceitos/referências/prévias/originais,
varal. Originais em NC_ASSETS_521 nunca modificados.
