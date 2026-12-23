# PERSONAGENS 5.12 — continuidade e interação

- Continuidade entre os 108 quadros: suavização exponencial substituída por
  mola criticamente amortecida (offset/escala/rotação) em
  `CharacterPresentation`, independente de FPS; contato mais rígido (snap de
  impacto), demais fases com follow-through natural. Sem crossfade entre
  anatomias, nenhum quadro removido.
- Hold final de derrota/vitória preservado (`end.gd`: defeat59_03_down nos
  quadros 52 e 67). Sera restore_cloak/restore_sera_face intactos.
- Interação carta↔personagem: hover/seleção e preparação existentes
  preservados; ativação ganha curva de transferência de energia
  carta→personagem; cancelar não consome recursos e retorna ao repouso.
- Sincronia de contato via Sequence59 inalterada.

Status: IMPLEMENTADO E VALIDADO (autoteste, end.gd, vídeo 11).
Pendente: validação em aparelho Android físico (sem aparelho disponível).
