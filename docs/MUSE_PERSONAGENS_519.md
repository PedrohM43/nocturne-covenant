# MUSE_PERSONAGENS_519

- **Sera**: identidade aprovada intacta; nenhum quadro redesenhado nesta
  fase. Respiração/olhar/piscar do rig preservados.
- **Rinne**: `attack_mid_return` estava espelhado (escudo à direita, fita à
  esquerda) e com cabeça ~26% menor. Quadro novo gerado com vizinhos reais
  como referência, inspecionado em folha antes/depois + GIF: escudo à
  esquerda, cabeça ~245px vs ~249px do recover, canvas 600×804 RGBA,
  chroma 0px. Integrado em `seq518/attack_mid_return.webp` da cópia 519;
  original em `NC_ASSETS_519/characters/rinne/`.
- **Kaelen**: idle era o mais morto (breath_y 1,4, período 5,2s, tecido
  acoplado 0,25). Rig 5.19: breath_y 2,2, breath_sx 0,0050, head_y 0,85,
  cloth_rot 0,60 desacoplado, wind 1,55 — respiração e presença perceptíveis
  sem deslocamento rígido.
- **Vex**: idle discreto demais (cloth 0,50/franja 0,15 acoplados). Rig
  5.19: breath_y 2,4, cloth_rot 0,95 e bangs_rot 0,55 desacoplados,
  back_hair 0,90, wind 2,45 — cabelo/tecido com atraso próprio, capuz/
  máscara/acessórios consistentes (sem troca de quadros).
Verificação: autoteste ref519_idle_amplitudes + vídeos 15/16/19/20.
