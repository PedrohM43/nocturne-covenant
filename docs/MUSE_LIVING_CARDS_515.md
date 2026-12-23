# Fase 5.15 — Living Cards

## Diagnóstico (medido, não presumido)
Simulação local do compositor 5.14 vs arte original hi (336x504, frame_01):
Vex 85,7% dos pixels com luminância <20/255 (original 62,2%); Kaelen 60,5%
(original 44,6%). Causas: (1) `shadow_veil` em BLEND_MODE_MUL sobre o sujeito
com RGB de pixels transparentes escuro (média 37,8,33) escurecendo a carta
inteira; (2) camadas declaradas `screen` caíam na mistura alpha padrão com
fumaça escura (RGB ~17-20), escurecendo em vez de clarear; (3) as lâminas da
adaga/espada quase não existiam nas camadas segmentadas.

## Correções P0
- Vex: véu multiply movido para ATRÁS do sujeito (opacidade 0,30), fundo e
  sujeito com boost localizado (1,18/1,22), energia espectral em screen real,
  nova camada `13_dagger_glint` extraída da arte hi original (polígono da
  lâmina, screen). Inspeção real no jogo: recorte comparável à auditoria
  (x 17-44%, y 26-90%) de 86,1% <20/255 (5.14) para 28,8% (5.15); adaga,
  figura encapuzada e energia verde legíveis, atmosfera escura preservada.
- Kaelen: correção de importação das brasas preservada, fissuras em emission,
  energia carmesim em screen, nova `13_blade_glint` da arte original; lâmina
  vertical legível com reflexo metálico e brasas próximas/distantes.
- Sera: chama add reforçada, fios mágicos em screen, luz violeta localizada
  via máscara (mão/cabelo/roupa), near-white 0,02% na inspeção (sem estouro).
- Rinne: atmosfera com parallax maior, runas em screen, refração do escudo e
  feixe do farol reforçados; movimento ambiental perceptível com cursor parado.

## Sistema (P1)
Shader único `assets/fx/card_living515.gdshader` (passe único, sem backbuffer,
gl_compatibility Windows/Android): blends reais alpha/additive/screen/
multiply ponderado por alpha/emission; máscaras 10_light (luz localizada com
pulso irregular e queda por distância da origem), 11_emission (brilho contido
onde a máscara manda) e 12_depth (deslocamento interno por profundidade)
efetivamente consumidas; parallax por camada + deriva autônoma + tilt do
cursor/toque; curvas de pulso independentes por camada (flame/pulse/rise/
sine) com fases próprias — as quatro cartas não sincronizam. Qualidade
repouso/hover/inspeção/ativação atenua camadas frontais sem removê-las;
movimento reduzido congela o tempo do shader. `CardLayeredArt` reescrito:
1 nó por carta (antes pilha de TextureRects), cache LRU 128, fallback para
pintura base se recurso faltar, `validate_profile()` para testes/inventário.

## Coreografia e transferência (P2)
Compra/hover/arraste/inspeção/cancelamento preservados e validados por
eventos reais (qa515_interact 5/5, incluindo hold modal sem jogar e primeiro
clique após fechar). Transferência de energia agora usa os 6 componentes por
herói (core/trail/ring/burst/fragment/dissipation): burst na origem localizada
da ilustração, fragmentos ao longo da curva carta→herói, dissipação no herói e
no alvo no contato; amplitude por categoria (ataque/aoe 1,15, defesa 0,95,
cura 0,8, Epifania/sinergia x1,35). Regras de combate intactas.
