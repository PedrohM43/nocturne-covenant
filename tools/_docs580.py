import pathlib, sys, json
sys.stdout.reconfigure(encoding="utf-8", errors="replace")
r = pathlib.Path(r"C:\Users\King\Downloads\Nocturne Covenant\01 Atual\p1_VISUAL_523")
p = r/"PROGRESSO_CONTINUO.md"; s = p.read_text(encoding="utf-8")
if "## 5.77-5.80" not in s:
    s += """
## 5.77-5.80 (2026-12-17)
- 5.77: "Ego Skill" em ingles ao jogador corrigido para "Suprema" (4 descricoes de potencial em TownDB, cabecalho do cartao em TownScene, ajuda do menu). Capturas rev577 potencial/ajuda antes/depois (960/1280/ultrawide) inspecionadas; autoteste fonte all_passed.
- 5.78: cursor de maozinha em todo botao do tema (ThemeUI.style_button), botoes do topo do run e tile da pilha; tile da pilha com anel de foco distinto do hover (focus=hover residual). Capturas rev578 pilha antes/depois inspecionadas.
- 5.79: tile da pilha mostrava tipo cru em ingles (ATTACK/SKILL); agora _type_pt (ATAQUE/HABILIDADE/MALDICAO). Captura rev579 depois inspecionada.
- Marco 5.80: EXE 876303400 EA35F5BC...7391, APK 794328695 D97D0729...9989, QA 25/29/12 orfaos 0, autoteste fonte+EXE all_passed (godot.log do perfil), disco ~74,0 GB.
"""
    p.write_text(s, encoding="utf-8", newline="")
status = """# STATUS ATUAL - Desenvolvimento Visual Continuo (5.23+)

- Fase atual: 5.80 marco concluido; proxima 5.81 backlog/re-auditoria
- Desenvolvimento: `01 Atual/p1_VISUAL_523`; base `p1_CITY_522` preservada; saves intactos, perfis isolados; disco ~74,0 GB
- Concluido: 5.23-5.76 (ver PROGRESSO_CONTINUO.md); 5.77 "Ego Skill"->"Suprema" nos textos ao jogador (potencial/ajuda, rev577 antes/depois inspecionados); 5.78 cursor de maozinha nos botoes do tema/topo do run/tile da pilha + anel de foco no tile; 5.79 tipo da carta em portugues no tile da pilha (ATAQUE/HABILIDADE, rev579)
- Marco 5.80: EXE 876303400 EA35F5BC...7391, APK 794328695 D97D0729...9989, QA 25/29/12 orfaos 0, autoteste fonte+EXE all_passed (godot.log do perfil)
- Pendencias: cliques ultrawide 13/16 (cover, asset faltante); poses e arte do Poco em ASSETS_NECESSARIOS.md sem creditos; Android fisico/toque pendentes; texto do resumo de derrota repete linhas da vitoria (decisao de texto)
- Proxima acao: 5.81 backlog impacto x exposicao/custo + re-auditoria periodica; marco no conjunto relevante (tools/_marco580.ps1 modelo); conferir save.json E settings.json do perfil antes de evidencias e normalizar ao fim; scripts PowerShell via arquivo .ps1 + -ExecutionPolicy Bypass -File
- Atualizado: 2026-12-17
"""
(r/"STATUS_ATUAL.md").write_text(status, encoding="utf-8", newline="")
prox = """# PROXIMOS PASSOS
1. 5.81 backlog impacto x exposicao / custo; re-auditoria periodica.
2. Marco export+QA 25/29/12+autoteste fonte/EXE a cada conjunto relevante (tools/_marco580.ps1 modelo).
3. Antes de gravar/benchmark: conferir save.json E settings.json do perfil isolado (flags de evidencia recontaminam o save) e normalizar ao fim.
4. Pendencia conhecida: cliques ultrawide 13/16 (cover) - ver BUGS_CONHECIDOS.md.
"""
(r/"PROXIMOS_PASSOS.md").write_text(prox, encoding="utf-8", newline="")
# normalize profile check
prof = r/"build/VisualContinuous/testes/profile523/Godot/app_userdata/Nocturne Covenant"
for name in ["save.json","settings.json"]:
    d = json.loads((prof/name).read_text(encoding="utf-8"))
    print(name, d.get("city_quality"), d.get("reduced_motion"))
print("docs580 ok")
