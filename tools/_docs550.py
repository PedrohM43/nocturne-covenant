# -*- coding: utf-8 -*-
import io, json
p = r"C:\Users\King\Downloads\Nocturne Covenant\01 Atual\p1_VISUAL_523"
prog = """

## 5.50 reduzido/qualidades/subpaineis/opcoes (2026-12-17)
- Capturas rev550_* antes/depois inspecionadas: cidade/combate reduzido, cidade baixa/media, potencial, cartas, opcoes, confirmar. Cidade baixa coesa; potencial/cartas com vazio morto sob o conteudo.
- Achado: perfil isolado contaminado (save.json medio + reduced_motion true) - evidencias recentes rodaram nesse estado; flags de evidência recontaminam o save ao sair. Perfil normalizado para alto/false ao fim do ciclo; conferir save.json alem de settings.json antes de gravar/benchmark.
- Correcao: marca dagua unica do retrato (alpha 0,07) atras de todo o painel direito de Personagens, substituindo a do dialogo da 5.49; recapturas potencial/dialogo inspecionadas.
- Autoteste fonte pos-5.50 registrado no log; proxima 5.51 backlog impacto / marco no conjunto.
"""
io.open(p + r"\PROGRESSO_CONTINUO.md", "a", encoding="utf-8", newline="").write(prog)
s = io.open(p + r"\STATUS_ATUAL.md", encoding="utf-8").read()
s = s.replace("5.49 CONCLUIDA (re-auditoria dialogos/formacao/pilhas/guia/resolucoes); proxima 5.50 backlog/re-auditoria",
              "5.50 CONCLUIDA (reduzido/qualidades/subpaineis, perfil normalizado); proxima 5.51 backlog/marco")
s = s.replace("5.49 guia dourado sem referencias externas, pilha legivel, marca dagua no dialogo",
              "5.49 guia dourado sem referencias externas, pilha legivel; 5.50 marca dagua painel direito, perfil QA normalizado alto/sem reduzido")
s = s.replace("5.50 backlog impacto x exposicao/custo + re-auditoria periodica; marco export+QA no conjunto relevante (tools/_marco548.ps1 modelo)",
              "5.51 backlog impacto x exposicao/custo + marco export+QA 25/29/12+autoteste fonte/EXE (tools/_marco548.ps1 modelo); conferir save.json do perfil antes de evidencias")
io.open(p + r"\STATUS_ATUAL.md", "w", encoding="utf-8", newline="").write(s)
prox = """# PROXIMOS PASSOS
1. 5.51 backlog impacto x exposicao / custo + marco export+QA 25/29/12+autoteste fonte/EXE (tools/_marco548.ps1 modelo).
2. Antes de gravar/benchmark: conferir save.json E settings.json do perfil isolado (flags de evidencia recontaminam o save).
3. Pendencia conhecida: cliques ultrawide 13/16 (cover) - ver BUGS_CONHECIDOS.md.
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
    print("PROFILE", f, "alto/false")
print("DOCS550 DONE")
