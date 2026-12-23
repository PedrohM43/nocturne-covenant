# marco 5.54 documentos + status
import io, re
p = r"C:\Users\King\Downloads\Nocturne Covenant\01 Atual\p1_VISUAL_523"
with io.open(p+r"\PROGRESSO_CONTINUO.md","a",encoding="utf-8",newline="") as f:
    f.write("""
## Marco pos-5.53 / 5.54 (2026-12-17)
- EXE 876289432 sha256 5C4AB3A1...A1; APK 794324599 0313C6AB...07; disco 79,47 GB.
- QA cidade 25/25, navegacao 29/29, expedicao 12/12, orfaos 0; autoteste fonte all_passed e EXE exit 0.
- Proxima: 5.55 backlog impacto x exposicao/custo + re-auditoria periodica.
""")
s = io.open(p+r"\STATUS_ATUAL.md",encoding="utf-8").read()
s = s.replace("5.53 CONCLUIDA (chefe ato2 legivel); proxima 5.54 backlog/re-auditoria","5.54 MARCO pos-5.53 exportado QA verde; proxima 5.55 backlog/re-auditoria")
s = s.replace("Marco 5.51: EXE 876289272 0295B33F...7E63, APK 794324599 1F4A6A89...C0E","Marco 5.54: EXE 876289432 5C4AB3A1...A1, APK 794324599 0313C6AB...07")
s = s.replace("disco ~79,5 GB","disco ~79,5 GB")
io.open(p+r"\STATUS_ATUAL.md","w",encoding="utf-8",newline="").write(s)
print("DOCS554 OK")
import re, os
prof = p + r"\build\VisualContinuous\testes\profile523\Godot\app_userdata\Nocturne Covenant"
for fn in ("save.json","settings.json"):
    fp = os.path.join(prof, fn)
    if os.path.exists(fp):
        c = io.open(fp, encoding="utf-8").read()
        c = re.sub(r'"city_quality": "[a-z]+"', '"city_quality": "alto"', c)
        c = re.sub(r'"reduced_motion": (true|false)', '"reduced_motion": false', c)
        io.open(fp,"w",encoding="utf-8",newline="").write(c)
print("PERFIL NORMALIZADO")
