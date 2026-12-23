import io
P = r"C:\Users\King\Downloads\Nocturne Covenant\01 Atual\p1_VISUAL_523"
def app(rel, txt):
    with io.open(P + "\\" + rel, "a", encoding="utf-8", newline="") as f:
        f.write(txt)
def write(rel, txt):
    io.open(P + "\\" + rel, "w", encoding="utf-8", newline="").write(txt)
app("PROGRESSO_CONTINUO.md", "- 5.48 re-auditoria loja/fogueira/mapa/extremos coesos (capturas rev548 inspecionadas); marco pos-5.47: EXE 876288616 sha256 85EA274D...FE02, APK 794324599 E6C14601...C662; QA 25/25 29/29 12/12 orfaos 0; autoteste 126/126 fonte e EXE.\n")
app("CHANGELOG_VISUAL.md", "\n## 5.48\n- Re-auditoria loja/fogueira/mapa 2340/loja e combate 960: coesos, sem correcao necessaria.\n- Marco export+QA pos-5.47 verde (25/29/12, autoteste fonte+EXE 126/126).\n")
s = io.open(P + "\\STATUS_ATUAL.md", encoding="utf-8").read()
s = s.replace("5.47 CONCLUIDA; proxima 5.48", "5.48 CONCLUIDA (marco pos-5.47); proxima 5.49")
s = s.replace("Autoteste fonte 5.47 all_passed", "Marco 5.48: EXE 876288616 85EA274D...FE02, APK 794324599 E6C14601...C662, QA 25/29/12 orfaos 0, autoteste 126/126 fonte+EXE")
s = s.replace("5.48 backlog", "5.49 backlog")
write("STATUS_ATUAL.md", s)
write("PROXIMOS_PASSOS.md", """# PROXIMOS PASSOS
1. 5.49 backlog impacto x exposicao / custo; re-auditoria periodica (dialogos cidade, formacao, guia/pilhas, resolucoes restantes).
2. Marco export+QA 25/29/12+autoteste fonte/EXE a cada conjunto relevante (tools/_marco548.ps1 modelo).
3. Pendencia conhecida: cliques ultrawide 13/16 (cover) - ver BUGS_CONHECIDOS.md.
""")
print("DOCS548 OK")
