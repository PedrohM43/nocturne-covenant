# LIVING ART 5.12 — ilustrações em camadas

Shader `card_living_art.gdshader` reescrito em três camadas com ciclos
independentes e dessincronizados, preservando grade 5.7, máscaras medidas
(foco/proteção) e os 38 perfis da 5.11:

- **L1 atmosfera** (fundo escuro/pouco saturado): deriva lenta de névoa/luz,
  ciclo ~9 s.
- **L2 energia** (máscara saturação×brilho×foco, região protegida anulada):
  fluxo localizado por identidade, pulsação irregular (duas senoides
  incomensuráveis), reflexo variável perto do foco.
- **L3 frente por identidade**: Sera línguas de chama (ruído esticado
  subindo, duas escalas independentes); Kaelen brasas com trajetória própria
  + fissuras pulsando; Rinne feixe varrendo + anel de refração respirando;
  Vex véus espectrais laterais + fragmentos suspensos; arcano runas orbitais;
  eco fantasma instável. Motes internos em todas, densos na ativação.

Estados/qualidade: repouso econômico (quality 0, sem L1/L3), hover 1,
arrastar/inspeção/ativação 2. `inspect_amt` amplia expressividade;
`activation_amt` converge deslocamento e partículas para o foco.
Movimento perceptível com cursor parado (vídeos 02–06, close-ups em inspeção).
Anatomia protegida: nenhum deslocamento na região protegida, sem ondulação
global. Limite honesto: separação física das pinturas em camadas desenhadas
exigiria assets novos — ver `ASSETS_NECESSARIOS_512.md`.

Status: IMPLEMENTADO E VALIDADO visualmente nos 4 pilotos; demais 34 artes
usam as mesmas famílias por modo (prancha all38 em evidencias/cartas).
