# CITY522 — Implementação

- Superfície dedicada opaca em tela cheia; TownScene oculta todo o
  shell antigo enquanto a cidade está aberta (sem personagens/botões
  pelas laterais, sem duplicados, sem clique em ocultos).
- Câmera cover cinematográfica: preenche a tela preservando a
  proporção, entrada suave aproximada abrindo para a vista geral,
  zoom direcionado ao cursor, arraste com inércia, limites que nunca
  revelam fora da composição, foco nas construções, retorno elegante,
  mouse/teclado/toque (pinça por eventos do viewport).
- Parallax proporcional discreto (0,20) com camadas estáveis quando
  inadequadas; hotspots/atmosfera/população no plano da arte.
- Chrome reconstruído: cabeçalho fino (Véspera, ciclo, Cinzas,
  Esperança do Farol, Presentes, configurações, fechar) e rodapé
  (Esquadrão, Distritos, Visão geral, bússola, Iniciar Expedição).
  Qualidade gráfica e som nas configurações.
- 16 distritos, 6 funcionais preservados; marcadores pequenos,
  hover com luz localizada + nome/função, seleção com aproximação,
  colisão de rótulos com prioridade/reposicionamento/ocultação
  contextual, sem polígonos de depuração.
- Interiores contínuos cidade→aproximação→véu de névoa→interior→
  retorno com câmera restaurada; identidade por local (cor de
  ambiente e partículas próprias), painel translúcido, retratos.
- Áudio ambiental existente com crossfade, respeitando mute/volume.
- Transição cancelável; scripts de exportação/validação com
  referências atualizadas para 5.22.
