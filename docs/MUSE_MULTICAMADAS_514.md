# MULTICAMADAS 5.14
Componentes: CardLayerProfile (dados: textura/ordem/offset/escala/rotacao/pivot/opacidade/profundidade/parallax/mascara/blend/velocidade/fase/curva/sequencia/intensidade/ativacao), CardLayeredArt (compositor, cache LRU 96, qualidade 0 repouso/1 hover/2 inspecao/3 ativacao/-1 suspenso, fallback pintura 5.12), shaders card_layer_composite/card_depth_parallax/card_energy_layer/card_light_response.
10 camadas visuais/piloto + light/emission/depth. Blends alpha/add/screen(multiply Vex). Sequencias sob demanda pelo cache.
## Tabela das 38
| id | dono | tipo | camadas | quadros | efeitos | integracao | validacao | futuro |
|---|---|---|---|---|---|---|---|---|
| curse_nightmare_echo | curse | shader procedural por identidade | 0 | 0 | - | INTEGRADO | VALIDADO (all38) | - |
| dark_tide_whisper | dark | shader procedural por identidade | 0 | 0 | - | INTEGRADO | VALIDADO (all38) | - |
| extra_spare | extra | reserva | 0 | 0 | - | NAO JOGAVEL | all38 | - |
| kaelen_blood_vow | kaelen | shader procedural por identidade | 0 | 0 | - | INTEGRADO | VALIDADO (all38) | - |
| kaelen_cold_stance | kaelen | movimento discreto/iluminacao | 0 | 0 | - | INTEGRADO | VALIDADO (all38) | - |
| kaelen_crimson_sweep | kaelen | shader procedural por identidade | 0 | 0 | - | INTEGRADO | VALIDADO (all38) | - |
| kaelen_dark_cleave | kaelen | shader procedural por identidade | 0 | 0 | - | INTEGRADO | VALIDADO (all38) | - |
| kaelen_execution | kaelen | shader personalizado + transferencia | 0 | 0 | energia kaelen | INTEGRADO (procedural) | VALIDADO (all38) | camadas parciais futuras |
| kaelen_final_verdict | kaelen | shader personalizado + transferencia | 0 | 0 | energia kaelen | INTEGRADO (procedural) | VALIDADO (all38) | camadas parciais futuras |
| kaelen_iron_slash | kaelen | multicamadas+loop | 12 | 12 | transferencia kaelen | INTEGRADO | VALIDADO (video) | - |
| kaelen_spare | kaelen | reserva | 0 | 0 | - | NAO JOGAVEL | all38 | - |
| rinne_anchor_pulse | rinne | shader procedural por identidade | 0 | 0 | - | INTEGRADO | VALIDADO (all38) | - |
| rinne_ash_bastion | rinne | shader personalizado + transferencia | 0 | 0 | energia rinne | INTEGRADO (procedural) | VALIDADO (all38) | camadas parciais futuras |
| rinne_beacon_guard | rinne | multicamadas+loop | 12 | 12 | transferencia rinne | INTEGRADO | VALIDADO (video) | - |
| rinne_calm_breath | rinne | movimento discreto/iluminacao | 0 | 0 | - | INTEGRADO | VALIDADO (all38) | - |
| rinne_contain_strike | rinne | shader procedural por identidade | 0 | 0 | - | INTEGRADO | VALIDADO (all38) | - |
| rinne_immortal_aegis | rinne | shader personalizado + transferencia | 0 | 0 | energia rinne | INTEGRADO (procedural) | VALIDADO (all38) | camadas parciais futuras |
| rinne_scarlet_counter | rinne | shader procedural por identidade | 0 | 0 | - | INTEGRADO | VALIDADO (all38) | - |
| rinne_spare | rinne | reserva | 0 | 0 | - | NAO JOGAVEL | all38 | - |
| sera_abyss_pact | sera | shader personalizado + transferencia | 0 | 0 | energia sera | INTEGRADO (procedural) | VALIDADO (all38) | camadas parciais futuras |
| sera_ash_rite | sera | shader procedural por identidade | 0 | 0 | - | INTEGRADO | VALIDADO (all38) | - |
| sera_crimson_eclipse | sera | shader personalizado + transferencia | 0 | 0 | energia sera | INTEGRADO (procedural) | VALIDADO (all38) | camadas parciais futuras |
| sera_dark_surge | sera | shader procedural por identidade | 0 | 0 | - | INTEGRADO | VALIDADO (all38) | - |
| sera_nightmare_lance | sera | shader procedural por identidade | 0 | 0 | - | INTEGRADO | VALIDADO (all38) | - |
| sera_occult_cloak | sera | movimento discreto/iluminacao | 0 | 0 | - | INTEGRADO | VALIDADO (all38) | - |
| sera_spare | sera | reserva | 0 | 0 | - | NAO JOGAVEL | all38 | - |
| sera_veil_flame | sera | multicamadas+loop | 12 | 16 | transferencia sera | INTEGRADO | VALIDADO (video) | - |
| syn_anchored_blade | syn | shader personalizado + transferencia | 0 | 0 | energia syn | INTEGRADO (procedural) | VALIDADO (all38) | camadas parciais futuras |
| syn_ash_oath | syn | shader personalizado + transferencia | 0 | 0 | energia syn | INTEGRADO (procedural) | VALIDADO (all38) | camadas parciais futuras |
| syn_double_eclipse | syn | shader personalizado + transferencia | 0 | 0 | energia syn | INTEGRADO (procedural) | VALIDADO (all38) | camadas parciais futuras |
| vex_broken_feint | vex | shader procedural por identidade | 0 | 0 | - | INTEGRADO | VALIDADO (all38) | - |
| vex_quick_dagger | vex | multicamadas+loop | 12 | 12 | transferencia vex | INTEGRADO | VALIDADO (video) | - |
| vex_shadow_dance | vex | shader personalizado + transferencia | 0 | 0 | energia vex | INTEGRADO (procedural) | VALIDADO (all38) | camadas parciais futuras |
| vex_spare | vex | reserva | 0 | 0 | - | NAO JOGAVEL | all38 | - |
| vex_thousand_fangs | vex | shader personalizado + transferencia | 0 | 0 | energia vex | INTEGRADO (procedural) | VALIDADO (all38) | camadas parciais futuras |
| vex_toxic_smile | vex | movimento discreto/iluminacao | 0 | 0 | - | INTEGRADO | VALIDADO (all38) | - |
| vex_venom_fan | vex | shader procedural por identidade | 0 | 0 | - | INTEGRADO | VALIDADO (all38) | - |
| vex_zero_edge | vex | shader procedural por identidade | 0 | 0 | - | INTEGRADO | VALIDADO (all38) | - |
