# AUDITORIA INICIAL 519 — Etapa Zero

Base: `01 Atual/p1_MUSE_518` (cópia enxuta `p1_MUSE_519`: 2.857 arquivos, 125,8 MB).
Método: inventário completo de assets (2.542 arquivos em `assets/`), leitura de
código/cenas/presets/docs 518, medições de luminância das 38 artes (5.18),
inspeção de referências. Correspondência doc × implementação conferida nos
itens abaixo; divergência da Sera confirmada resolvida (quadros no EXE
reexportado, autoteste 116/116 com sera=7 — registrado em PROGRESSO_518).

## Inventário real
- 33 cartas jogáveis no CardDB (7/herói + 3 sinergias + 2 especiais), todas
  multicamadas A4+B11+C14+D4; 5 reservas E fora do baralho. Confirmado.
- Assets: webp 1.174 (84,8 MB), png 80 (36,8 MB — retratos/motion/inimigos),
  motion de personagens 550 arquivos/52,6 MB (maior bloco), fx/ui cards59
  ~12,4 MB, inimigos animados 15 folhas idle.
- 15 inimigos (2 chefes, elites e normais), 1 arte + folha idle 4 quadros cada.
- Áudio: nenhum arquivo — 100% sintetizado em runtime (AudioManager).
- Telas reais: MainMenu, TownScene (cidade), RunScene (mapa/eventos/loja/
  descanso/recompensas/resumo), SquadFormation, BattleView, inspeção, opções.
- Duplicados reais: apenas 2 pares nome+tamanho (camadas pequenas, ~14 KB).
- Exportação 5.18: `all_resources` excluindo só docs/build/shots — tools/
  (dezenas de .py/.ps1 de QA), *.md/*.csv/*.json iam no pacote. EXE 608 MB e
  APK 527 MB contra 126 MB de fonte: texturas VRAM (BPTC/ASTC+mipmaps) de
  1.254 imagens dominam; o restante é resíduo de ferramentas/documentos.

## Problemas classificados
### P0 — impede jogar / perda de progresso
- Nenhum encontrado na auditoria inicial.

### P1 — prejudica significativamente a experiência
1. Cache de texturas das cartas sem orçamento de bytes (LRU 192): ~230 MB
   após sinergias na 5.18 — risco em Android modesto.
2. Cartas mais escuras com legibilidade baixa no tamanho da mão:
   `vex_zero_edge` (68,1% pixels escuros), `vex_thousand_fangs` (71,3%),
   `kaelen_blood_vow` (50,7%), `vex_venom_fan`, `dark_tide_whisper`.
3. Idle de Kaelen (breath_y 1,4, período 5,2 s) e Vex (tecido/franja
   acoplados e fracos) perceptivelmente mais mortos que Rinne/Sera.
4. `rinne/attack_mid_return` espelhado (escudo à direita) e cabeça ~26%
   menor que os vizinhos — quebra de continuidade visível.
5. Pacote de exportação com ferramentas/documentos de QA desnecessários.

### P2 — visual/funcional perceptível
6. Ritmo de movimento interno uniforme entre cartas B/C/D (mesma frequência
   base) — mão tende a pulsar em conjunto.
7. Idle de inimigos idêntico para todos os tiers (mesma freq/amplitude).
8. Áudio sem dedupe: compra múltipla/floaters empilham o mesmo som; faltam
   feedbacks de compra/descarte/cancelar/cura/hover; volumes não normalizados.
9. Menu principal sem explicação de finalidade; primeira partida sem dica.
10. PNGs de retrato/motion grandes (36,8 MB) — candidatos a otimização
    futura com cuidado (rostos), não nesta fase sem evidência visual.

### P3 — refinamento
11. Folhas fx/ui cards59 grandes (sheets ~1–1,6 MB) — revisar uso real.
12. Tooltips escassos fora do combate (cidade/loja/eventos).
13. Benchmark absoluto exige PC ocioso (carga externa variável nas fases
    anteriores) — registrar condições sempre.

## Correções executadas nesta fase
Ver MUSE_CHANGELOG_519.md. Fichas individuais das 33 cartas em
MUSE_CARTAS_519.md (ordenadas da pior para a melhor); inventário de
inimigos em MUSE_INIMIGOS_519.md.
