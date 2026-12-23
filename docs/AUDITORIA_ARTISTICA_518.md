# AUDITORIA ARTÍSTICA 518 — estado da 5.17 e prioridades

Método: folha de contato das 38 artes (`evid/contact_38.png`), medições de luminância/saturação por arte (fração de pixels <20/255, média, saturação), documentos e vídeos 5.17, código de apresentação. Critérios 0–10: ilustração, identidade, legibilidade, contraste, iluminação, composição, profundidade, naturalidade, continuidade, impacto, integração, coerência. A nota "geral" resume os 12; "legibilidade medida" deriva da fração escura.

| Carta | Classe | Geral 5.17 | Legibilidade medida | % escuro | Prioridade 5.18 |
|---|---|---|---|---|---|
| sera_veil_flame | A | 8.6 | 8.3 | 21.5% | refinar luz/movimento interno |
| rinne_beacon_guard | A | 8.6 | 9.5 | 4.7% | refinar luz/movimento interno |
| kaelen_iron_slash | A | 8.6 | 6.6 | 42.5% | refinar luz/movimento interno |
| vex_quick_dagger | A | 8.6 | 5.1 | 61.3% | refinar luz/movimento interno |
| sera_abyss_pact | B | 7.6 | 8.1 | 23.6% | camadas/loop próprios, aproximar dos pilotos |
| sera_crimson_eclipse | B | 7.6 | 9.4 | 7.8% | camadas/loop próprios, aproximar dos pilotos |
| kaelen_execution | B | 7.6 | 6.8 | 40.6% | camadas/loop próprios, aproximar dos pilotos |
| kaelen_final_verdict | B | 7.6 | 7.8 | 27.2% | camadas/loop próprios, aproximar dos pilotos |
| rinne_immortal_aegis | B | 7.6 | 9.5 | 5.6% | camadas/loop próprios, aproximar dos pilotos |
| rinne_ash_bastion | B | 7.6 | 9.5 | 2.9% | camadas/loop próprios, aproximar dos pilotos |
| vex_shadow_dance | B | 7.6 | 5.8 | 52.3% | camadas/loop próprios, aproximar dos pilotos |
| vex_thousand_fangs | B | 7.6 | 4.3 | 71.3% | camadas/loop próprios, aproximar dos pilotos |
| syn_double_eclipse | B | 7.6 | 8.1 | 23.2% | camadas/loop próprios, aproximar dos pilotos |
| syn_ash_oath | B | 7.6 | 9.5 | 5.3% | camadas/loop próprios, aproximar dos pilotos |
| syn_anchored_blade | B | 7.6 | 9.4 | 7.2% | camadas/loop próprios, aproximar dos pilotos |
| curse_nightmare_echo | C | 6.2 | 9.2 | 10.0% | ganhar multicamada individualizada |
| dark_tide_whisper | C | 6.2 | 6.4 | 45.2% | ganhar multicamada individualizada |
| kaelen_blood_vow | C | 6.2 | 5.9 | 50.7% | ganhar multicamada individualizada |
| kaelen_crimson_sweep | C | 6.2 | 7.8 | 27.0% | ganhar multicamada individualizada |
| kaelen_dark_cleave | C | 6.2 | 7.2 | 34.7% | ganhar multicamada individualizada |
| rinne_anchor_pulse | C | 6.2 | 9.5 | 5.5% | ganhar multicamada individualizada |
| rinne_contain_strike | C | 6.2 | 9.5 | 3.1% | ganhar multicamada individualizada |
| rinne_scarlet_counter | C | 6.2 | 9.5 | 6.3% | ganhar multicamada individualizada |
| sera_ash_rite | C | 6.2 | 9.0 | 12.0% | ganhar multicamada individualizada |
| sera_dark_surge | C | 6.2 | 9.0 | 12.1% | ganhar multicamada individualizada |
| sera_nightmare_lance | C | 6.2 | 9.5 | 4.4% | ganhar multicamada individualizada |
| vex_broken_feint | C | 6.2 | 7.0 | 36.9% | ganhar multicamada individualizada |
| vex_venom_fan | C | 6.2 | 6.0 | 49.7% | ganhar multicamada individualizada |
| vex_zero_edge | C | 6.2 | 4.6 | 68.1% | ganhar multicamada individualizada |
| rinne_calm_breath | D | 6.0 | 9.5 | 2.5% | animação discreta elegante |
| kaelen_cold_stance | D | 6.0 | 8.5 | 18.5% | animação discreta elegante |
| sera_occult_cloak | D | 6.0 | 9.5 | 5.1% | animação discreta elegante |
| vex_toxic_smile | D | 6.0 | 5.5 | 56.2% | animação discreta elegante |
| extra_spare | E | 5.5 | 9.3 | 8.5% | só organização/auditoria, fora do baralho |
| kaelen_spare | E | 5.5 | 6.8 | 39.5% | só organização/auditoria, fora do baralho |
| rinne_spare | E | 5.5 | 8.9 | 13.8% | só organização/auditoria, fora do baralho |
| sera_spare | E | 5.5 | 9.5 | 6.0% | só organização/auditoria, fora do baralho |
| vex_spare | E | 5.5 | 5.7 | 53.2% | só organização/auditoria, fora do baralho |

## Achados principais
- Artes da Vex são as mais escuras do conjunto (thousand_fangs 71,3% e zero_edge 68,1% de pixels <20/255; quick_dagger 61,3%): qualquer camada nova deve preservar ou aumentar legibilidade localizada, nunca escurecer (regressão 5.14 não pode voltar).
- Classe B (11) tem separação local documentada, inferior aos pilotos: fundo reconstruído e loop warp; prioridade é movimento interno real perceptível em tamanho normal com cursor parado.
- Classes C (14) e D (4) não tinham multicamada na 5.17: 18 das 33 jogáveis estáticas — maior sensação de protótipo ao lado das 15 animadas.
- Personagens: 56 quadros 5.17 melhoraram continuidade; restam retorno/recuperação e expressões; defense_mid_close da Vex seguia inconsistente (candidato v02 desde a 5.15).
- Inimigos: idle era respiração de escala com balanço calculado e não aplicado; sem antecipação visual de ação iminente.
- Números de combate podiam empilhar no mesmo alvo sem deslocamento, prejudicando leitura em multi-alvo.
- Cut-in de Suprema tinha faixa/retrato/acento por herói, mas sem motivo visual próprio de cada Suprema.

## Implementação decorrente (5.18)
- P2/P3: 33 jogáveis multicamadas (C/D novas com fundo reconstruído, sujeito mascarado, energia/glint/máscaras e loop de 12 quadros); B refinadas; sinergias dupla origem preservadas.
- P4: quadros MID518 desenhados (retorno/recuperação/dissipação/expressões) + correção Vex defesa, idle desincronizado existente refinado.
- P5: floaters com faixas anti-sobreposição e contorno reforçado; motivos de Suprema por herói no cut-in.
- P6: idle de inimigo ancorado na base com balanço defasado e inclinação de antecipação.
- P7: níveis de apresentação 0–5, preload seletivo, cache limitado.
