import io
base = r"C:\Users\King\Downloads\Nocturne Covenant\01 Atual\p1_VISUAL_523"
with io.open(base + r"\PROGRESSO_CONTINUO.md", "a", encoding="utf-8", newline="") as f:
    f.write("""
## 5.46 recompensa/resumo/ato2/chefe2 (2026-12-17)
- Capturas rev546_* inspecionadas: ato2/chefe2/resumo coesos; recompensa pegava o clarao (shot_frame 64->240 em battle_speed 1.0), painel legivel na recaptura.
- Emoji residual removido da linha Presente para a cidade na recompensa.
- Autoteste fonte pos-5.46 registrado; proxima 5.47 backlog impacto.
""")
with io.open(base + r"\CHANGELOG_VISUAL.md", "a", encoding="utf-8", newline="") as f:
    f.write("- 5.46 captura de recompensa no painel; emoji residual da recompensa removido.\n")
s = io.open(base + r"\STATUS_ATUAL.md", encoding="utf-8").read()
s = s.replace("5.45 CONCLUIDA", "5.46 CONCLUIDA").replace("proxima 5.46 backlog/re-auditoria", "proxima 5.47 backlog/re-auditoria")
s = s.replace("5.45 encontro/praca/construir/esquadrao", "5.45 encontro/praca/construir/esquadrao; 5.46 recompensa/resumo/ato2")
s = s.replace("5.46 backlog impacto", "5.47 backlog impacto")
io.open(base + r"\STATUS_ATUAL.md", "w", encoding="utf-8", newline="").write(s)
print("docs ok")
