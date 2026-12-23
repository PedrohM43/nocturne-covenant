# MUSE_INIMIGOS_519 — inventário e refinamento

15 inimigos: arte única + folha idle de 4 quadros (`assets/anim/enemies/<id>_idle.webp`),
sombra de contato, intenção legível, reação/knock, antecipação quando a ação
está iminente, derrota com dissipação temática (boss_death nos chefes).

| Inimigo | Tier | Idle | Reação | Derrota | Observação |
|---|---|---|---|---|---|
| Soberano do Eclipse | boss | 4q + respiração pesada 5.19 | knock/anticipação | boss_death | presença reforçada (amp/freq próprios) |
| O Arauto da Maré Zero | boss | idem | idem | boss_death | idem |
| Inquisidor do Véu | elite | 4q + idle tenso 5.19 | idem | dissipação | — |
| Cavaleiro Sem Nome | elite | idem | idem | idem | — |
| Guardião do Abismo | elite | idem | idem | idem | — |
| Devorador Abissal | normal | 4q + idle leve 5.19 | idem | idem | frequente |
| Acólito da Fenda | normal | idem | idem | idem | frequente |
| Sentinela Oca / Eco Rastejante / Predador da Espiral / Horror da Maré + variantes abissais (8) | normal | idem | idem | idem | variantes compartilham silhueta |

5.19: personalidade de idle por tier+semente do id (chefe lento/pesado
freq 0,85 amp 4,6; elite tenso 1,85/3,0; normal 1,45/3,4, variação ±25%),
respiração de escala maior nos chefes, sem deslize rígido, movimento
reduzido preservado. Sem mudança de atributos/regras. Pendência: fases
mecânicas de chefe e quadros de reação desenhados ficam para a Fase 6.
