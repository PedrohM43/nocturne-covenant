import io, re, os
p = r"C:\Users\King\Downloads\Nocturne Covenant\01 Atual\p1_VISUAL_523"
with io.open(p+r"\PROGRESSO_CONTINUO.md","a",encoding="utf-8",newline="") as f:
    f.write("""
## 5.56 re-auditoria eventos/estados de combate e carta (2026-12-17)
- Capturas rev556_* antes/depois inspecionadas (folha 12 + evento/epifania/hover/mao8 tamanho real): eventos 3/7/11 e extremos coesos; modal de epifania assentado legivel com arte e escolhas claras.
- Defeito real de evidencia: epifania/hover/mao8/status/telegrafia eram capturados no frame 30/42, durante compra/fade, parecendo cartas de perfil e modal transparente. Correcao so no hook QA: estados persistentes e epifania no frame 90; recapturas assentadas sem SCRIPT ERROR.
- Autoteste fonte pos-5.56 all_passed; proxima 5.57 backlog impacto / marco no conjunto relevante.
""")
with io.open(p+r"\CHANGELOG_VISUAL.md","a",encoding="utf-8",newline="") as f:
    f.write("- 5.56: timing de captura QA assentado (epifania/hover/mao/status/telegrafia); eventos re-auditados coesos.\n")
s = io.open(p+r"\STATUS_ATUAL.md",encoding="utf-8").read()
s = s.replace("5.55 CONCLUIDA (interiores presentes); proxima 5.56 backlog/re-auditoria", "5.56 CONCLUIDA (eventos/estados assentados); proxima 5.57 backlog/re-auditoria")
s = s.replace("5.55 interiores presentes", "5.55 interiores presentes; 5.56 eventos/estados assentados")
s = s.replace("Proxima acao: 5.54 backlog", "Proxima acao: 5.57 backlog")
io.open(p+r"\STATUS_ATUAL.md","w",encoding="utf-8",newline="").write(s)
prof = p + r"\build\VisualContinuous\testes\profile523\Godot\app_userdata\Nocturne Covenant"
for fn in ("save.json","settings.json"):
    fp = os.path.join(prof, fn)
    if os.path.exists(fp):
        c = io.open(fp, encoding="utf-8").read()
        c = re.sub(r'"city_quality": "[a-z]+"', '"city_quality": "alto"', c)
        c = re.sub(r'"reduced_motion": (true|false)', '"reduced_motion": false', c)
        io.open(fp,"w",encoding="utf-8",newline="").write(c)
print("DOCS556 OK")
