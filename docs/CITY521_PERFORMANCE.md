# CITY521 — Performance

Método: `tools/perf_city521.tscn`, 1280×720, perfil isolado, 3 rodadas
na 5.21 (CSV/JSON brutos em `build/City521/performance/`). A 5.19 não
foi modificada para medir (sem ferramenta equivalente nela); ela foi
executada no mapa entre rodadas e os números absolutos da cidade nova
são os abaixo. Carga externa (frente VALDORNE no mesmo PC) pode variar
rodadas; órfãos 0 em todos os segmentos.

| Segmento | FPS (3 rodadas) | Frame médio | P95 | Textura |
|---|---|---|---|---|
| Repouso no mapa | 84–88 | ~11,7 ms | ~13,4 ms | 41 MB |
| Navegação entre distritos | 97–107 | ~9,7 ms | ~12 ms | 41 MB |
| Zoom/arraste | 105–112 | ~9,2 ms | ~11,2 ms | 41 MB |
| Interior (taverna) | 403–422 | ~2,4 ms | ~3,2 ms | 45 MB |
| Qualidade baixa | 95–101 | ~10,2 ms | ~11,7 ms | 45 MB |
| Movimento reduzido | ~211 | ~4,7 ms | ~5,8 ms | 45 MB |

Qualidade escala partículas/população/névoa/chuva/reflexos/parallax/
inércia. Interiores carregam sob demanda (só o fundo aberto).
