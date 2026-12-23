# ASSETS NECESSÁRIOS
Herdado da 5.22 (ver docs/CITY522_ASSETS_FALTANTES.md): mestre nativo 4K de Véspera, camadas pintadas, extensões ultrawide, máscara de água pintada, posições pintadas de chaminés/lanternas, habitantes com oclusão. Detalhar prompts antes de qualquer geração (sem autorização de créditos).

## 5.25 - poses/camadas de personagem faltantes (sem creditos autorizados)
Rig atual: 7 camadas (back_hair/cloth/torso/arm/accessory/head/bangs) + 14 poses de acao por protagonista + atlas de 8 expressoes + piscadas. Faltam para articulacao plena:
1. Camada de pernas/quadril separada por protagonista (prioridade alta; 600x804, transparente, alinhada ao recorte atual) - permitiria transferencia de peso real nos pes em vez de deslocamento do tronco. Prompt: "full-body dark gothic anime character lower body layer only, same costume as reference portrait, transparent background, painterly, matching lighting, legs and hips isolated for 2D rigging, no torso, no head".
2. Pose de exaustao/colapso ajoelhada por protagonista (media; 600x804 transparente). Prompt: "dark gothic anime character kneeling exhausted, head bowed, same identity and costume as reference, transparent background, painterly".
3. Pose de vitoria com gesto proprio por protagonista (media). Prompt: "dark gothic anime character restrained victory gesture, melancholic not cheerful, same identity/costume as reference, transparent background, painterly".
4. Mao/braco de conjuracao em 2-3 angulos por protagonista (baixa) para antecipacao de cast sem pose inteira nova.

## 5.65 - arte de evento duplicada (sem creditos autorizados)
poco_moedas.webp e ponte_ossos.webp sao o mesmo arquivo (SHA-256 C6D3FA46096F..., 600x800, ponte sobre abismo) - a arte serve a Ponte de Ossos; falta a do Poco das Moedas Afogadas (prioridade media; 600x800, opaco, mesmo estilo pintado sombrio dos demais eventos). Prompt: "dark gothic painterly illustration, ancient stone well in a flooded ruined plaza at night, drowned gold coins glinting under black water inside the well mouth, teal and amber light, mist, no characters, no text, vertical composition". Mitigacao atual: recorte inferior + veu esverdeado no EventView.
