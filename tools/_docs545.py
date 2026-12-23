import io
base = r"C:\Users\King\Downloads\Nocturne Covenant\01 Atual\p1_VISUAL_523"
with io.open(base + r"\PROGRESSO_CONTINUO.md", "a", encoding="utf-8", newline="") as f:
    f.write("""
## 5.45 encontro/praca/construir/esquadrao (2026-12-17)
- Hook charview:encontro; capturas rev545_* antes/depois inspecionadas: encontro/praca coesos sem correcao.
- Ajustes: rodape Construir titulos ciano->dourado e corpo 12->13px; esquadrao nao-selecionado dim 0,78->0,86 (Kaelen legivel).
- Autoteste fonte pos-5.45 registrado abaixo; proxima 5.46 backlog impacto.
""")
with io.open(base + r"\CHANGELOG_VISUAL.md", "a", encoding="utf-8", newline="") as f:
    f.write("- 5.45 rodape Construir dourado/legivel; esquadrao nao-selecionado mais claro.\n")
s = io.open(base + r"\STATUS_ATUAL.md", encoding="utf-8").read()
s = s.replace("5.44 CONCLUIDA; marco pos-5.44 CONCLUIDO; proxima 5.45 backlog/re-auditoria",
              "5.45 CONCLUIDA; marco pos-5.44 CONCLUIDO; proxima 5.46 backlog/re-auditoria")
s = s.replace("5.44 painel Cartas corrigido (estava vazio)",
              "5.44 painel Cartas corrigido (estava vazio); 5.45 encontro/praca/construir/esquadrao")
s = s.replace("5.45 re-auditoria encontro/praca detalhe/construir detalhe + backlog impacto",
              "5.46 backlog impacto x exposicao/custo + re-auditoria periodica")
io.open(base + r"\STATUS_ATUAL.md", "w", encoding="utf-8", newline="").write(s)
print("docs ok")
