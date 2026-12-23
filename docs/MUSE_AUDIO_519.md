# MUSE_AUDIO_519

Áudio 100% sintetizado em runtime (nenhum arquivo, nenhum som protegido):
ui_click, card_play, slash, shield, stress, breakdown, chime, victory,
ego_ult, weak_break, epiphany, cutin, relic_tap, ambient_drone.

Problemas encontrados: mesmo som empilhava em compra múltipla/floaters;
faltavam feedbacks de compra/descarte/cancelar/cura/hover; volumes iguais
para sons de importância distinta.
5.19: dedupe de 70 ms por som, limite de 3 vozes idênticas simultâneas,
volume por som (SFX_VOLUME_DB), 5 sons novos sintetizados (card_draw,
card_discard, cancel, heal, hover) ligados a compra e cura; configurações
do jogador e volume do sistema intactos. Autoteste ref519_audio_feedbacks.
