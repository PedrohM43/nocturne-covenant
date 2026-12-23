import pathlib
p = pathlib.Path(r"C:\Users\King\Downloads\Nocturne Covenant\01 Atual\p1_VISUAL_523")
s = (p / "STATUS_ATUAL.md").read_text(encoding="utf-8")
s = s.replace("5.41 CONCLUIDA; marco pos-5.40 CONCLUIDO; proxima 5.42 backlog/re-auditoria",
              "5.42 CONCLUIDA; marco pos-5.40 CONCLUIDO; proxima 5.43 backlog/re-auditoria")
s = s.replace("5.41 mute SOM/MUDO e loja sem emoji",
              "5.41 mute SOM/MUDO e loja sem emoji; 5.42 barra do run sem cinza padrao (fundo void+borda dourada) e captura loja pos-reveal")
s = s.replace("5.42 re-auditoria telas restantes (opcoes/ajuda/dialogo/potencial/loja/evento)",
              "5.43 re-auditoria telas restantes (opcoes/ajuda/dialogo/potencial) e interiores ambientais")
(p / "STATUS_ATUAL.md").write_text(s, encoding="utf-8")
with open(p / "CHANGELOG_VISUAL.md", "a", encoding="utf-8") as f:
    f.write("- 5.42 barra superior do run: fundo void atras (cinza padrao vazava), alpha 0.72, borda dourada; captura da loja apos reveal.\n")
with open(p / "PROGRESSO_CONTINUO.md", "a", encoding="utf-8") as f:
    f.write("- 5.42 concluida e inspecionada (loja/evento/fogueira/mapa/combate antes/depois).\n")
print("docs ok")
