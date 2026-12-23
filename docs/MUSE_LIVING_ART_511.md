# NOCTURNE COVENANT — Fase 5.11: Ilustrações Vivas

Movimento localizado dentro da pintura — nunca a imagem inteira balançando.
Cada carta tem foco de energia medido na própria arte (centroide dos pixels
saturados/brilhantes), retângulo protegido (rosto/mão/anatomia) quando
necessário e um modo de movimento coerente com o dono. A máscara de energia é
derivada da pintura (saturação × brilho × distância ao foco): só acende e se
move onde a arte já tem energia, preservando rostos, olhos, mãos, elementos
rígidos, textos e molduras.

## Identidades
- **Rinne (BEAM)** — energia protetora dourada, metal e geometria ritualística:
  feixe varrendo, escudo com refração respirando, runas e centelhas douradas,
  estabilidade. Tons frios individuais preservados.
- **Kaelen (EMBER)** — carmesim, brasas e incisão: brasas subindo, fissuras
  emissivas pulsando, glint direcional na lâmina, fumaça controlada. Peso, não
  explosão.
- **Sera (FLAME)** — violeta sobrenatural, névoa e elegância: a chama do véu
  ondula localmente sobre a mão (mão e rosto protegidos por máscara),
  filamentos e motes suspensos, símbolos arcanos; na ativação a chama da carta
  conecta com a conjuração da Sera.
- **Vex (WISP)** — sombra espectral e agilidade: véus fluindo ao longo da
  lâmina, fragmentos, reflexos breves e dissipação nas extremidades, sem
  escurecer os tons originais.
- **Sinergias (ARCANE)** — runas orbitais e pulso arcano.
- **Maldição (ECHO)** — eco instável com dissipação nas bordas.

## Pilotos (perfis individuais)
- `rinne_beacon_guard` — feixe do farol varre/pulsa, escudo ciano respira,
  motes dourados; título sobre área clara corrigido com faixa adaptativa.
- `kaelen_iron_slash` — brasas sobem do solo rachado, fissuras pulsam, glint
  viaja pela espada central.
- `sera_veil_flame` — chama violeta ondula sobre a mão protegida; demonstração
  principal da 5.11.
- `vex_quick_dagger` — véus verdes fluem pela adaga diagonal, glint breve,
  mão enluvada protegida.

## Foil e material
Especular estilizado e Fresnel de borda respondem à inclinação e ao estado
(repouso discreto, hover presente, showcase máximo), sem arco-íris nem
plástico, sem cobrir informações. A moldura recebe energia do dono percorrendo
a ornamentação.

## Nitidez
Artes reextraídas em 2× das folhas-mestre existentes (336×504; paisagem
672×336), recorte técnico sem gerar imagem. Carta ampliada nítida em
1280×720 e acima.

## Assets futuros (não gerados nesta etapa)
Nenhuma carta exige arte nova para o efeito atual. Se um dia quiserem camadas
pintadas separadas (ex.: chama da Sera como camada alpha própria, feixe do
farol isolado), o ganho seria deslocamento maior sem distorção; hoje o
movimento é por máscara/deslocamento UV localizado e foi validado visualmente.

## Tabela das 38 cartas

| ID | Carta | Dono | Perfil | Efeito interno | Ativação | Material | Validação | Assets futuros |
|---|---|---|---|---|---|---|---|---|
| `curse_nightmare_echo` | Eco do Pesadelo | neutral | ECHO | eco instável, filamentos e dissipação nas bordas | showcase instável → dissipação em eco | eco do pesadelo | QA all38 + autoteste | nenhuma |
| `dark_tide_whisper` | Sussurro da Maré | sera | FLAME | chama do véu ondulando localmente, névoa e motes violetas | showcase → voo até o alvo no contato da sequência do dono | véu violeta sobrenatural | QA all38 + autoteste | nenhuma |
| `extra_spare` | (arte reserva) | extra | ARCANE | filamentos arcanos | sem carta jogável; perfil pronto | arcano | QA all38 + autoteste | nenhuma |
| `kaelen_blood_vow` | Voto Sangrento | kaelen | EMBER | brasas subindo, fissuras emissivas, glint na lâmina | showcase → voo até o alvo no contato da sequência do dono | aço escuro e carmesim | QA all38 + autoteste | nenhuma |
| `kaelen_cold_stance` | Postura Fria | kaelen | EMBER | brasas subindo, fissuras emissivas, glint na lâmina | showcase → energia ao dono/aliados com o gesto do dono | aço escuro e carmesim | QA all38 + autoteste | nenhuma |
| `kaelen_crimson_sweep` | Varredura Carmesim | kaelen | EMBER | brasas subindo, fissuras emissivas, glint na lâmina | showcase → voo até o alvo no contato da sequência do dono | aço escuro e carmesim | QA all38 + autoteste | nenhuma |
| `kaelen_dark_cleave` | Corte Sombrio | kaelen | EMBER | brasas subindo, fissuras emissivas, glint na lâmina | showcase → voo até o alvo no contato da sequência do dono | aço escuro e carmesim | QA all38 + autoteste | nenhuma |
| `kaelen_execution` | Lâmina da Execução | kaelen | EMBER | brasas densas e fissura emissiva central | showcase → voo até o alvo no contato da sequência do dono | aço escuro e carmesim | QA all38 + autoteste | nenhuma |
| `kaelen_final_verdict` | Veredito Final | kaelen | EMBER | brasas subindo, fissuras emissivas, glint na lâmina | showcase → voo até o alvo no contato da sequência do dono | aço escuro e carmesim | QA all38 + autoteste | nenhuma |
| `kaelen_iron_slash` | Golpe de Ferro | kaelen | EMBER | brasas subindo, fissuras emissivas, glint na lâmina | showcase → voo até o alvo no contato da sequência do dono | aço escuro e carmesim | QA all38 + autoteste | nenhuma |
| `kaelen_spare` | (arte reserva) | kaelen | EMBER | brasas subindo, fissuras emissivas, glint na lâmina | sem carta jogável; perfil pronto | aço escuro e carmesim | QA all38 + autoteste | nenhuma |
| `rinne_anchor_pulse` | Pulso da Âncora | rinne | BEAM | feixe/escudo refrativo, runas e centelhas douradas | showcase → energia ao dono/aliados com o gesto do dono | ouro ritualístico | QA all38 + autoteste | nenhuma |
| `rinne_ash_bastion` | Bastião de Cinzas | rinne | BEAM | feixe/escudo refrativo, runas e centelhas douradas | showcase → energia ao dono/aliados com o gesto do dono | ouro ritualístico | QA all38 + autoteste | nenhuma |
| `rinne_beacon_guard` | Guarda do Farol | rinne | BEAM | feixe/escudo refrativo, runas e centelhas douradas | showcase → energia ao dono/aliados com o gesto do dono | ouro ritualístico | QA all38 + autoteste | nenhuma |
| `rinne_calm_breath` | Respiração Serena | rinne | BEAM | luz calma pulsa em ondas concentricas | showcase → energia ao dono/aliados com o gesto do dono | ouro ritualístico | QA all38 + autoteste | nenhuma |
| `rinne_contain_strike` | Golpe de Contenção | rinne | BEAM | feixe/escudo refrativo, runas e centelhas douradas | showcase → voo até o alvo no contato da sequência do dono | ouro ritualístico | QA all38 + autoteste | nenhuma |
| `rinne_immortal_aegis` | Égide Imortal | rinne | BEAM | feixe/escudo refrativo, runas e centelhas douradas | showcase → energia ao dono/aliados com o gesto do dono | ouro ritualístico | QA all38 + autoteste | nenhuma |
| `rinne_scarlet_counter` | Impacto Escarlate | rinne | BEAM | feixe/escudo refrativo, runas e centelhas douradas | showcase → voo até o alvo no contato da sequência do dono | ouro ritualístico | QA all38 + autoteste | nenhuma |
| `rinne_spare` | (arte reserva) | rinne | BEAM | feixe/escudo refrativo, runas e centelhas douradas | sem carta jogável; perfil pronto | ouro ritualístico | QA all38 + autoteste | nenhuma |
| `sera_abyss_pact` | Pacto Abissal | sera | FLAME | chama do véu ondulando localmente, névoa e motes violetas | showcase → energia ao dono/aliados com o gesto do dono | véu violeta sobrenatural | QA all38 + autoteste | nenhuma |
| `sera_ash_rite` | Rito de Cinzas | sera | FLAME | chama do véu ondulando localmente, névoa e motes violetas | showcase → voo até o alvo no contato da sequência do dono | véu violeta sobrenatural | QA all38 + autoteste | nenhuma |
| `sera_crimson_eclipse` | Eclipse Carmesim | sera | FLAME | chama do véu ondulando localmente, névoa e motes violetas | showcase → voo até o alvo no contato da sequência do dono | véu violeta sobrenatural | QA all38 + autoteste | nenhuma |
| `sera_dark_surge` | Súbito do Abismo | sera | FLAME | chama do véu ondulando localmente, névoa e motes violetas | showcase → energia ao dono/aliados com o gesto do dono | véu violeta sobrenatural | QA all38 + autoteste | nenhuma |
| `sera_nightmare_lance` | Lança do Pesadelo | sera | FLAME | chama do véu ondulando localmente, névoa e motes violetas | showcase → voo até o alvo no contato da sequência do dono | véu violeta sobrenatural | QA all38 + autoteste | nenhuma |
| `sera_occult_cloak` | Manto Oculto | sera | FLAME | chama do véu ondulando localmente, névoa e motes violetas | showcase → energia ao dono/aliados com o gesto do dono | véu violeta sobrenatural | QA all38 + autoteste | nenhuma |
| `sera_spare` | (arte reserva) | sera | FLAME | chama do véu ondulando localmente, névoa e motes violetas | sem carta jogável; perfil pronto | véu violeta sobrenatural | QA all38 + autoteste | nenhuma |
| `sera_veil_flame` | Chama do Véu | sera | FLAME | chama do véu ondulando localmente, névoa e motes violetas | showcase → voo até o alvo no contato da sequência do dono | véu violeta sobrenatural | QA all38 + autoteste | nenhuma |
| `syn_anchored_blade` | Lâmina Ancorada | kaelen | ARCANE | runas orbitais e pulso arcano de sinergia | showcase → voo até o alvo no contato da sequência do dono | arcano de sinergia | QA all38 + autoteste | nenhuma |
| `syn_ash_oath` | Juramento das Cinzas | rinne | ARCANE | runas orbitais e pulso arcano de sinergia | showcase → energia ao dono/aliados com o gesto do dono | arcano de sinergia | QA all38 + autoteste | nenhuma |
| `syn_double_eclipse` | Eclipse Duplo | vex | ARCANE | runas orbitais e pulso arcano de sinergia | showcase → voo até o alvo no contato da sequência do dono | arcano de sinergia | QA all38 + autoteste | nenhuma |
| `vex_broken_feint` | Finta Quebrada | vex | WISP | véus espectrais fluindo, fragmentos e glint breve | showcase → voo até o alvo no contato da sequência do dono | sombra espectral | QA all38 + autoteste | nenhuma |
| `vex_quick_dagger` | Adaga Sorrateira | vex | WISP | véus espectrais fluindo, fragmentos e glint breve | showcase → voo até o alvo no contato da sequência do dono | sombra espectral | QA all38 + autoteste | nenhuma |
| `vex_shadow_dance` | Dança das Sombras | vex | WISP | fragmentos espectrais dissipam nas bordas | showcase → energia ao dono/aliados com o gesto do dono | sombra espectral | QA all38 + autoteste | nenhuma |
| `vex_spare` | (arte reserva) | vex | WISP | véus espectrais fluindo, fragmentos e glint breve | sem carta jogável; perfil pronto | sombra espectral | QA all38 + autoteste | nenhuma |
| `vex_thousand_fangs` | Mil Presas Tóxicas | vex | WISP | véus espectrais fluindo, fragmentos e glint breve | showcase → voo até o alvo no contato da sequência do dono | sombra espectral | QA all38 + autoteste | nenhuma |
| `vex_toxic_smile` | Sorriso Tóxico | vex | WISP | véus espectrais fluindo, fragmentos e glint breve | showcase → voo até o alvo no contato da sequência do dono | sombra espectral | QA all38 + autoteste | nenhuma |
| `vex_venom_fan` | Leque Venenoso | vex | WISP | véus espectrais fluindo, fragmentos e glint breve | showcase → voo até o alvo no contato da sequência do dono | sombra espectral | QA all38 + autoteste | nenhuma |
| `vex_zero_edge` | Lâmina Zero | vex | WISP | véus espectrais fluindo, fragmentos e glint breve | showcase → voo até o alvo no contato da sequência do dono | sombra espectral | QA all38 + autoteste | nenhuma |

Observação honesta: 33 cartas são jogáveis no CardDB; 5 são artes reserva
(`rinne_spare`, `kaelen_spare`, `sera_spare`, `vex_spare`, `extra_spare`) que
receberam perfil, arte 2× e validação visual na prancha, mas não entram em
partida.
