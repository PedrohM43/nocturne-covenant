# Fase 5.15 — Character Motion

32 quadros intermediários NOVOS desenhados (8/herói), gerados com os quadros
vizinhos reais + retrato de repouso como referência, inspecionados em folhas
de contato antes da integração (evidencias/personagens). Não são duplicações,
espelhamentos, crossfade nem deformação: poses intermediárias genuínas em
cast (raise/lower), damage (recoil/return), defense (close), ultimate
(release), victory (rise) e defeat (fall). A derrota da Vex agora mostra a
queda em transição (joelho cedendo, corpo tombando, cabeça baixa, adaga
escapando) em vez de apenas "sentada cansada"; vitória e derrota da Sera
claramente distintas; identidade/rosto da Sera preservados.

Integração data-driven em `Sequence59.MID515`: quadros em
`assets/portraits/motion/<heroi>/seq515/*.webp`, peso 0,8, escala/rotação/
offset interpolados dos vizinhos, duração total e instante de contato
preservados (sincronização de combate intacta). Arquivo ausente = fallback
automático para a sequência 5.14.

Ressalvas honestas: `vex/defense_mid_close` segura duas adagas (acessório
inventado, pouco visível em jogo); `kaelen/defense_mid_close` com a mão na
lâmina (lê como guarda de meia-espada); quadros da Vex com recorte mais curto
podem gerar leve "pop" de altura na base. Originais PNG em NC_ASSETS_515.
