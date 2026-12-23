# CITY5211 — Performance comparada (mesma ferramenta/cenários)

1280×720, 2 rodadas alternadas 5.21.1 × 5.21, dados brutos em
`build/City5211/performance` (JSON+CSV+log). Média das rodadas:

| Segmento | 5.21 fps/P95 | 5.21.1 fps/P95 |
|---|---|---|
| repouso mapa | 88 / 14,9 ms | 158 / 8,3 ms |
| navegação | 89 / 15,4 ms | 181 / 7,5 ms |
| zoom/arraste | 90 / 14,8 ms | 157 / 8,4 ms |
| interior | 342 / 4,4 ms | 331 / 4,4 ms |
| qualidade baixa | 107 / 12,2 ms | 160 / 8,2 ms |
| movimento reduzido | 312 / 4,7 ms | 236 / 5,9 ms |

Texturas: 163→203 MB no mapa (conjuntos desenhados), 166→237 MB
após interior. Draw calls mapa 324→499. Órfãos 0. Carga externa do PC
pode variar; não inferir ganho absoluto fora destas condições.
