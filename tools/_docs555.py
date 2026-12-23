import io, re, os
p = r"C:\Users\King\Downloads\Nocturne Covenant\01 Atual\p1_VISUAL_523"
with io.open(p+r"\PROGRESSO_CONTINUO.md","a",encoding="utf-8",newline="") as f:
    f.write("""
## 5.55 re-auditoria interiores restantes/formacao/ato2 (2026-12-17)
- Capturas rev555_* antes/depois inspecionadas (folha 12 + catedral tamanho real): formacao e ato2 coesos; interiores com pintura forte.
- Defeito real: painel ambiental com vazio morto no meio (marca dagua alpha 0,30 quase invisivel). Correcao: alpha 0,58, altura 300, descricao 15px; recaptura com identidade do distrito presente sem botao falso.
- Autoteste fonte pos-5.55 registrado; proxima 5.56 backlog impacto / marco no conjunto relevante.
""")
with io.open(p+r"\CHANGELOG_VISUAL.md","a",encoding="utf-8",newline="") as f:
    f.write("- 5.55: marca dagua do interior presente, descricao maior.\n")
s = io.open(p+r"\STATUS_ATUAL.md",encoding="utf-8").read()
s = s.replace("5.54 MARCO pos-5.53 exportado QA verde; proxima 5.55 backlog/re-auditoria","5.55 CONCLUIDA (interiores presentes); proxima 5.56 backlog/re-auditoria")
s = s.replace("5.53 chefe ato2 legivel","5.53 chefe ato2 legivel; 5.55 interiores presentes")
io.open(p+r"\STATUS_ATUAL.md","w",encoding="utf-8",newline="").write(s)
prof = p + r"\build\VisualContinuous\testes\profile523\Godot\app_userdata\Nocturne Covenant"
for fn in ("save.json","settings.json"):
    fp = os.path.join(prof, fn)
    if os.path.exists(fp):
        c = io.open(fp, encoding="utf-8").read()
        c = re.sub(r'"city_quality": "[a-z]+"', '"city_quality": "alto"', c)
        c = re.sub(r'"reduced_motion": (true|false)', '"reduced_motion": false', c)
        io.open(fp,"w",encoding="utf-8",newline="").write(c)
print("DOCS555 OK")
