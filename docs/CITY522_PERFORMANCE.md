# CITY522 — Performance comparada (mesma ferramenta/cenários)

1280x720, 2 rodadas alternadas 5.21.1 x 5.22, perfil isolado,
qualidade Alto conferida, dados brutos JSON/CSV/log em
`build/City522/performance`. Médias das rodadas:

| Segmento | 5.21.1 fps/P95 | 5.22 fps/P95 |
|---|---|---|
| repouso mapa | ~193 / 6,6 ms | ~328 / 4,1 ms |
| navegação | ~225 / 6,1 ms | ~302 / 4,6 ms |
| zoom/arraste | ~217 / 5,6 ms | ~364 / 3,5 ms |
| interior | ~498 / 2,6 ms | ~635 / 1,9 ms |
| qualidade baixa | ~209 / 6,3 ms | ~383 / 3,4 ms |
| movimento reduzido | ~324 / 4,1 ms | ~985 / 1,3 ms |

Draw calls no mapa: 499 -> 130. Texturas: ~203 -> ~201 MB no mapa,
~237 -> ~236 MB após interior. Órfãos 0 nas duas. Meta de 60 FPS
estáveis amplamente superada no PC de referência nestas condições;
carga externa de outro projeto no PC pode variar os números. FPS de
gravações com tempo fixo não foi usado como prova de performance.
