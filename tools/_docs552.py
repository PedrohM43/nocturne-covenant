# -*- coding: utf-8 -*-
import io, json
p = r"C:\Users\King\Downloads\Nocturne Covenant\01 Atual\p1_VISUAL_523"
prog = """

## 5.52 re-auditoria praca/construir/menu/interiores/resumo (2026-12-17)
- Capturas rev552_* antes/depois inspecionadas: praca, construir, menu, resumo, praca 960x540, construir 2340x1080, taverna 960x540, forja 2340x1080. Menu/resumo/construir/extremos coesos sem correcao.
- Defeito real: cabecalhos azuis genericos restantes (Vinculos entre o elenco, Arvore de Potencial, Cinzas disponiveis, feedback da praca) - dourados; acento arcano mantido so em detalhe pequeno e borda de dialogo.
- Autoteste fonte pos-5.52 registrado no log; proxima 5.53 backlog impacto.
"""
io.open(p + r"\PROGRESSO_CONTINUO.md", "a", encoding="utf-8", newline="").write(prog)
s = io.open(p + r"\STATUS_ATUAL.md", encoding="utf-8").read()
s = s.replace("5.51 MARCO pos-5.50 exportado e validado; proxima 5.52 backlog/re-auditoria",
              "5.52 CONCLUIDA (cabecalhos dourados praca/potencial/construir); proxima 5.53 backlog/re-auditoria")
s = s.replace("5.52 backlog impacto x exposicao/custo + re-auditoria periodica; marco no conjunto relevante; conferir save.json do perfil antes de evidencias",
              "5.53 backlog impacto x exposicao/custo + re-auditoria periodica; marco no conjunto relevante; conferir save.json do perfil antes de evidencias")
io.open(p + r"\STATUS_ATUAL.md", "w", encoding="utf-8", newline="").write(s)
d = p + r"\build\VisualContinuous\testes\profile523\Godot\app_userdata\Nocturne Covenant"
for f in ("save.json", "save_qa.json", "settings.json", "qa_settings.json"):
    fp = d + "\\" + f
    try:
        j = json.load(io.open(fp, encoding="utf-8"))
    except Exception:
        continue
    j["city_quality"] = "alto"; j["reduced_motion"] = False
    io.open(fp, "w", encoding="utf-8", newline="").write(json.dumps(j, indent=2, ensure_ascii=False))
print("DOCS552 DONE")
