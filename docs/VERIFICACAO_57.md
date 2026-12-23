# Auditoria das duas entregas · 15/12/2026

**Bloqueio de integração.** Os scripts entregues falham no Godot 4.7.2, tanto no [projeto](revisao57/src.log) como no [executável Windows](revisao57/win.log). A [captura do pacote](revisao57/cards57.log) também falhou ao carregar BattleView. O processo de autoteste iniciado às 12h11 pelo outro agente continuava aberto na auditoria, sem JSON de conclusão. Não o encerrei.

## Correção mínima para o agente de programação

1. Conferir alterações concorrentes antes de aplicar o [patch de três linhas](revisao57/correcao.patch). O comando `git apply --check docs/revisao57/correcao.patch` passou nesta revisão. A aplicação fica a cargo do agente de implementação.
2. Em CharacterPresentation.gd, linha 294, usar Vector2(csc, csc). A referência a psc impede a compilação mesmo no ramo nunca executado. Em SelfTestRunner.gd, linhas 1911 e 1925, declarar card_anim_ok e curves_distinct como bool.
3. Na cópia temporária com essas três alterações, `--headless --quit-after 5000 --self-test <arquivo>` passou em [82/82](revisao57/fix3.json), sem avisos ou erros. Repetir na fonte real e reexportar Windows e Android. Conferir logs, JSON e tempo limite. Não publicar os binários atuais. O APK não foi executado.
4. Completar vídeos, medições de desempenho, testes de reinício e documentação 5.7–5.9. A [comparação](revisao57/compare.png) usa a mesma mão a 1280×720, seed 57001 e 60 FPS fixos. Acima está a 5.6 exportada. Abaixo está a cópia temporária da 5.7 com a correção de escala. A arte ficou mais visível. Revisar contraste dos rótulos pequenos sobre o brilho da Guarda do Farol e a nitidez da carta ampliada. Os testes de parâmetros não demonstram a fluidez do ciclo completo.

## Produção visual

Validei os 178 caminhos do manifesto, dimensões declaradas, transparência RGBA e unicidade dos pixels decodificados. São 108 imagens de personagens e 70 de cartas. As seis molduras têm a área central transparente. Os 48 quadros de efeitos derivam de seis bases segundo o produtor. Os arquivos estão separados do jogo.

A inspeção da prancha de ataques e da sequência piloto da Rinne indica que os quadros 02 e 03 já se aproximam muito das poses seguintes. Conferir direção do rosto na entrada, continuidade da posição e escala antes de usar todos os intermediários. Testar a Rinne primeiro em reprodução lenta e normal. Não é necessário gerar o pacote inteiro novamente. Ver build/ProducaoVisual57/manifest/PENDENCIAS.md para as ressalvas de cada personagem.

Nenhum script ou pacote original foi alterado nesta auditoria.
