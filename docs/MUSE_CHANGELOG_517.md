# Changelog 5.15.1 + 5.16 + 5.17
## 5.15.1
- Removidos resíduos horizontais de alpha acima da cabeça em kaelen seq515 damage_mid_recoil/return (originais preservados em NC_ASSETS_517).
- Ferramenta tools/alpha_audit517.py audita todos os quadros (componentes desconectados, linhas residuais, pixels isolados, halos, bbox/centro) sem remoção automática.
- defense_mid_close Vex (duas adagas) e Kaelen (mão na lâmina) substituídos por quadros novos desenhados de uma arma/empunhadura correta.
- qa515_one_battle.gd: condição de saída corrigida (1 batalha).
- Warnings dos 5 IDs de reserva eliminados sem registrar cartas jogáveis (síntese de exibição só para artes reserva).
- Performance: shader não amostra slots vazios (layer_count), repouso das cartas a ~30 Hz, fx_canvas 30 Hz em repouso, escritas de estilo guardadas, cache de texturas 128→192.
## 5.16
- Loops desenhados novos nas 4 pilotos (Sera chama 16q, Rinne escudo/beam 12q, Kaelen brasas 12q, Vex wisps 12q) substituindo loops procedurais.
- Multicamadas individual nas 11 classe B (7 camadas + 3 máscaras + loop 12q por carta) = 15 cartas multicamadas.
- Sinergias com dupla origem de energia na transferência.
## 5.17
- 56 quadros intermediários desenhados novos (14/herói) em seq517, integrados via Sequence59.MID517 com fallback.
- Idle: variação discreta de olhar em ritmo próprio + acomodação de recuperação pós-ação.
- Testes ref517 (+6) = 112; qa517_battles 30 batalhas; perf517 CSV+JSON.
