# CITY522 — Auditoria inicial (5.21.1)

Evidências: `04 Auditorias/City5211_1797477361546` (revisao_visual,
960x540, 2340x1080) + código CityView/CameraController/LayerManager/
Atmosphere/Population/Lighting/Hotspot/InteriorView/Transition/
AssetRegistry e TownScene.

## Causas-raiz
1. Câmera fit-to-safe-area encaixava a pintura 16:9 inteira com
   letterbox e a CityView não tinha fundo opaco: a interface antiga
   (Ressonadores, abas, painéis) aparecia nas laterais e o mapa virava
   um retângulo sobre outra interface.
2. Cabeçalho de 62px, rodapé, hint, bússola e CTA competiam com a
   pintura; botão de qualidade na barra principal (aparência de dev).
3. Placas-placa grandes e permanentes dos 6 funcionais, sem detecção
   de colisão, cobrindo arquitetura e umas às outras.
4. Chuva desenhada em grade alpha 0,55 virava filtro diagonal; anéis
   elípticos e linhas de água fora da faixa aquática; névoa frontal
   alpha 0,5 em blocos; overlays de iluminação empilhados lavavam o
   contraste; janelas/lanternas/bandeiras/chaminés em posições
   aleatórias desconectadas da pintura.
5. Marcadores com glow circular grande em escala do mundo e polígono
   de hover geométrico visível.
6. Parallax 0,45 sobre camadas segmentadas da mesma composição com
   margem 1,06 (duplicação/bordas recortadas).
7. Habitantes grandes (até 66px de mundo) e fallback geométrico.
8. Interior com véu escuro uniforme e painel genérico; título
   espremido (descoberto no ciclo 1 da 5.22).
9. `export_city5211.ps1` com caminho de selftest apontando para a
   cópia anterior (referência velha).
