# -*- coding: utf-8 -*-
import io, json
p = r"C:\Users\King\Downloads\Nocturne Covenant\01 Atual\p1_VISUAL_523"
prog = """

## Marco pos-5.50 / 5.51 (2026-12-17)
- EXE 876289272 sha256 0295B33F...7E63; APK 794324599 1F4A6A89...C0E; disco 79,93 GB.
- QA cidade 25/25, navegacao 29/29, expedicao 12/12, orfaos 0; autoteste fonte all_passed e EXE exit 0 (resultado no godot.log do perfil).
- Proxima: 5.52 backlog impacto x exposicao/custo + re-auditoria periodica.
"""
io.open(p + r"\PROGRESSO_CONTINUO.md", "a", encoding="utf-8", newline="").write(prog)
s = io.open(p + r"\STATUS_ATUAL.md", encoding="utf-8").read()
s = s.replace("5.50 CONCLUIDA (reduzido/qualidades/subpaineis, perfil normalizado); proxima 5.51 backlog/marco",
              "5.51 MARCO pos-5.50 exportado e validado; proxima 5.52 backlog/re-auditoria")
s = s.replace("Marco 5.48: EXE 876288616 85EA274D...FE02, APK 794324599 E6C14601...C662, QA 25/29/12 orfaos 0, autoteste 126/126 fonte+EXE",
              "Marco 5.51: EXE 876289272 0295B33F...7E63, APK 794324599 1F4A6A89...C0E, QA 25/29/12 orfaos 0, autoteste fonte+EXE ok")
s = s.replace("5.51 backlog impacto x exposicao/custo + marco export+QA 25/29/12+autoteste fonte/EXE (tools/_marco548.ps1 modelo); conferir save.json do perfil antes de evidencias",
              "5.52 backlog impacto x exposicao/custo + re-auditoria periodica; marco no conjunto relevante; conferir save.json do perfil antes de evidencias")
io.open(p + r"\STATUS_ATUAL.md", "w", encoding="utf-8", newline="").write(s)
prox = """# PROXIMOS PASSOS
1. 5.52 backlog impacto x exposicao / custo; re-auditoria periodica.
2. Marco export+QA 25/29/12+autoteste fonte/EXE a cada conjunto relevante (tools/_marco551.ps1 modelo).
3. Antes de gravar/benchmark: conferir save.json E settings.json do perfil isolado (flags de evidencia recontaminam o save).
4. Pendencia conhecida: cliques ultrawide 13/16 (cover) - ver BUGS_CONHECIDOS.md.
"""
io.open(p + r"\PROXIMOS_PASSOS.md", "w", encoding="utf-8", newline="").write(prox)
d = p + r"\build\VisualContinuous\testes\profile523\Godot\app_userdata\Nocturne Covenant"
for f in ("save.json", "save_qa.json", "settings.json", "qa_settings.json"):
    fp = d + "\\" + f
    try:
        j = json.load(io.open(fp, encoding="utf-8"))
    except Exception:
        continue
    j["city_quality"] = "alto"; j["reduced_motion"] = False
    io.open(fp, "w", encoding="utf-8", newline="").write(json.dumps(j, indent=2, ensure_ascii=False))
print("DOCS551 DONE")
