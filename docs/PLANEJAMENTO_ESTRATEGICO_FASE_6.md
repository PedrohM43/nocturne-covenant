# PLANEJAMENTO ESTRATÉGICO — FASE 6 (somente planejamento)

Base: estado 5.19 (33 cartas, 4 heróis, 3 sinergias, Epifanias, Supremas,
cidade/mapa/eventos/loja/descanso/forja/relíquias, 15 inimigos, 2 chefes).
Nada aqui foi implementado na 5.19. Cada proposta: objetivo, benefício,
complexidade (P/M/G), dependências, riscos, assets, critério de aprovação,
prioridade (P0–P3).

## Diagnóstico
- Profundidade: decisões reais concentradas em energia/posicionamento de
  alvo; poucas cartas mudam o plano do turno seguinte (setup/payoff fraco).
- Identidade mecânica: heróis diferenciados por tema, mas arquétipos se
  sobrepõem (dano+escudo em todos); sinergias são 3 cartas, não um sistema.
- Variedade: 33 cartas sustentam ~2 builds/herói; relíquias/eventos/cidade
  existem mas com pouca interação entre si.
- Inimigos: 15 tipos, intenções legíveis; chefes sem fases mecânicas.
- Rejogabilidade: seed/mapa variam, mas o arco da run é previsível após
  algumas partidas; primeiras horas ensinam pouco do sistema de estresse.
- Subutilizados: estresse/Epifania (núcleo temático) pouco explorados como
  recurso; cidade como hub social/narrativo; reservas E como conteúdo.
- Riscos de estratégia dominante: escudo empilhável + cura barata;
  dano em área sem custo de oportunidade.

## 6.0 Fundamentos estratégicos
1. **Economia de estresse como recurso** — gastar estresse por efeitos
   fortes com risco de colapso. Benefício: identidade única. Complexidade G.
   Depende: balanceamento de Epifanias. Risco: frustração. Assets: UI/ícones.
   Critério: 3 builds viáveis usando estresse de formas distintas. P0.
2. **Intenções combinadas de inimigos** (duplas que se protegem/buffam).
   M. Depende: IA de intenção. Assets: nenhum. Critério: alvo prioritário
   muda por composição. P1.
3. **Telemetria local de balanceamento** (logs de run p/ análise do dono).
   P. Sem assets. Critério: relatório por carta (uso/vitória). P0.

## 6.1 Personagens e identidade mecânica
4. **Arquétipos fechados**: Rinne=âncora/contra-ataque, Kaelen=execução/
   sangramento, Sera=ritual/estresse, Vex=veneno/mobilidade; cartas fora
   do arquétipo viram raras. M. Risco: reduzir variedade inicial. P0.
5. **Passivas de trio** por combinação de heróis. M. Assets: ícones.
   Critério: escolha de trio muda o plano. P1.
6. **Supremas com escolha** (2 variantes por herói, escolhidas na cidade).
   M. Assets: VFX reaproveitado. P2.

## 6.2 Cartas e combinações
7. **Expansão 33→48 cartas** (3–4/herói + 3 sinergias novas), reaproveitando
   pipeline multicamadas. G (arte). Critério: fichas ≥7,5 na auditoria. P1.
8. **Cartas de setup/payoff e exaustão estratégica**. M. P1.
9. **Upgrades bifurcados na forja** (2 caminhos por carta). M. Assets: UI. P2.
10. **Reservas E como recompensa rara** (não jogáveis hoje). P. P2.

## 6.3 Inimigos e chefes
11. **Fases de chefe** (mudança de intenção/arte aos 50% PV). M. Assets:
    variantes de arte/VFX. Critério: chefe exige adaptação. P1.
12. **Elites com modificadores** (afixos). M. P2.
13. **Novos inimigos de ato 2** (6 tipos) com idle próprio. G (arte). P2.

## 6.4 Progressão e recompensas
14. **Meta-progressão horizontal** (desbloqueio de cartas/relíquias, sem
    poder bruto). M. Critério: derrota ainda avança coleção. P0.
15. **Relíquias com sinergia declarada** (tags). P/M. P1.
16. **Dificuldade ascendente opcional** (modificadores por ciclo). M. P2.

## 6.5 Eventos e exploração
17. **Eventos encadeados** (escolhas com memória entre nós). M. Assets:
    ilustrações pontuais. P1.
18. **Nós de risco/recompensa no mapa** legíveis. P. P2.

## 6.6 Cidade e relacionamentos
19. **Vínculos com heróis** (cenas curtas, bônus narrativo/mecânico leve).
    G (texto/arte). Critério: cidade visitada por desejo, não obrigação. P1.
20. **Serviços da cidade interligados** (forja/loja/descanso com moeda
    comum de decisão). M. P2.

## 6.7 Narrativa e conteúdo
21. **Arco do Eclipse em atos com finais por esperança do farol**. G. P1.
22. **Codex/lore desbloqueável**. P. Assets: texto. P3.

## 6.8 Balanceamento e rejogabilidade
23. **Simulador de balanceamento** (batalhas automatizadas em massa a
    partir do qa519_battles) + painel de outliers. M. P0.
24. **Sementes diárias/desafios** locais. P. P3.

## 6.9 Consolidação
25. **Polimento final + acessibilidade** (daltonismo em intenções, escala
    de UI, remapeamento). M. P1.
26. **Validação Android física** e perfis de qualidade por aparelho. M. P0
    antes de qualquer distribuição.

## Ordem recomendada
6.0 (telemetria+estresse) → 6.1 arquétipos → 6.8 simulador → 6.4 meta →
6.2 cartas → 6.3 chefes → 6.5/6.6/6.7 conteúdo → 6.9 consolidação.
Cada subfase: cópia própria, autotestes preservados, auditoria independente.
