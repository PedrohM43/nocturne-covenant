# BUGS CONHECIDOS
- (auditoria em andamento)
- Autoteste headless não conclui em ~25 min (sem JSON); com janela também lento (>12 min, CPU alta). Investigar etapa que espera; não declarar 126/126 sem evidência.
- Gravação --write-movie sai 1280x720 mesmo com --resolution 1920x1080 (probe). Investigar antes de declarar 1080p.
- ObjectDB leaked (2) ao sair em cenário chars_vex (pré-existente? verificar).
- P0 layout: em viewport maior que 1280x720 (stretch canvas_items/expand, ex. janela 1920x1080) o combate nao escala: personagens pequenos no canto, mao cortada (evidencia screenshots/_sheet_depois_ciclo2_ataques_1080p.jpg). Cidade trata via cover; combate/menus precisam de escala propria (5.30/5.32) sem regredir o ultrawide da cidade.
- P0 RECLASSIFICADO 2026-12-17 (5.30): layout pequeno em 1080p era artefato do override.cfg de gravacao (muda viewport base p/ 1920x1080; janela real 1028x753 no probe). Sem override, stretch canvas_items escala corretamente (folha _sheet_janela1080 inspecionada). content_scale_factor manual testado e REVERTIDO (quebraria janela real). Evidencias FullHD de combate seguem com layout nao representativo - preferir 720p real ou upscale declarado.
- QA cliques reais 17/18: em 2340x1080, cathedral/watcher_room nao abrem por clique direto e lower_docks sem ponto (13/16) - recorte cover ultrawide documentado desde 5.22 (distritos alcancaveis por arraste/foco/lista). Deterministico em 2 execucoes 2026-12-17; nao e regressao 5.29/5.30. Correcao futura: clique com foco previo no teste ou extensao ultrawide da pintura (asset faltante).
- 5.92 CORRIGIDO: bandeja de cartas fora da tela em 1280x720 (y=550/fundo 766) por reserva dupla do cabecalho (RunScene 56 + offset_top 64); agora y=496/fundo 712, soma de minimos 630, autoteste mao_592_limites_globais cobre cantos transformados.
- 5.92 CORRIGIDO em parte: cliques ultrawide 13/16 eram cabecalho de 80 px (margens PAD) cobrindo cathedral/watcher_room, nao so cover; cabecalho 48/rodape 60, primeiro clique 15/15 visiveis, lower_docks fora da vista com chip de indicacao + lista + arraste (extensao ultrawide da pintura segue asset faltante).

- 5.93: qa_hand592 intermitente sob contenÃ§Ã£o de CPU (inspecao_e_esc 37/38; base 0c18392 igual nas mesmas condiÃ§Ãµes; 38/38 na revalidaÃ§Ã£o). D01 retomada/mapa corrigido.

- 5.93.1 CORRIGIDO: D03-D11, integridade de saves, transacoes duplicadas e inspecao_e_esc (causa: espera fixa do teste; mao 38/38 x5). Pendencias de decisao em build\Fase5931\relatorios\BUGS_PENDENTES_5931.md.
