import pathlib, json, glob
r = pathlib.Path(r"C:\Users\King\Downloads\Nocturne Covenant\01 Atual\p1_VISUAL_523")
status = """# STATUS ATUAL - Desenvolvimento Visual Continuo (5.23+)

- Fase atual: 5.76 concluida; proxima 5.77 backlog/re-auditoria
- Desenvolvimento: `01 Atual/p1_VISUAL_523`; base `p1_CITY_522` preservada; saves intactos, perfis isolados; disco ~75,1 GB
- Concluido: 5.23-5.72 (ver PROGRESSO_CONTINUO.md); 5.73 anel de foco de teclado distinto do hover (hook --focus-qa, capturas rev573 antes/depois 960/1280/ultrawide inspecionadas); 5.74 slider de volume tematizado (trilha carvao, preenchimento dourado, puxador losango; rev574); marco 5.75 verde; 5.76 tema global de barra de rolagem/tooltip, foco nos botoes do topo do run, respiro nos rotulos Ato/Andar (rev576 ajuda/baralho antes/depois inspecionados, autoteste fonte all_passed)
- Marco 5.75: EXE 876298344 315E729C...3092, APK 794328695 75A1A88E...5469, QA 25/29/12 orfaos 0, autoteste fonte+EXE all_passed (godot.log do perfil)
- Pendencias: cliques ultrawide 13/16 (cover, asset faltante); poses e arte do Poco em ASSETS_NECESSARIOS.md sem creditos; Android fisico/toque pendentes; texto do resumo de derrota repete linhas da vitoria (decisao de texto)
- Proxima acao: 5.77 backlog impacto x exposicao/custo + re-auditoria periodica; marco no conjunto relevante (tools/_marco575.ps1 modelo); conferir save.json E settings.json do perfil antes de evidencias e normalizar ao fim
- Atualizado: 2026-12-17
"""
(r / "STATUS_ATUAL.md").write_text(status, encoding="utf-8", newline="")
prox = """# PROXIMOS PASSOS
1. 5.77 backlog impacto x exposicao / custo; re-auditoria periodica.
2. Marco export+QA 25/29/12+autoteste fonte/EXE a cada conjunto relevante (tools/_marco575.ps1 modelo).
3. Antes de gravar/benchmark: conferir save.json E settings.json do perfil isolado (flags de evidencia recontaminam o save) e normalizar ao fim.
4. Pendencia conhecida: cliques ultrawide 13/16 (cover) - ver BUGS_CONHECIDOS.md.
"""
(r / "PROXIMOS_PASSOS.md").write_text(prox, encoding="utf-8", newline="")
with open(r / "PROGRESSO_CONTINUO.md", "a", encoding="utf-8", newline="") as f:
    f.write("- 5.73 foco de teclado: focus=hover substituido por anel dourado vazado (ThemeUI.focus_ring) + font_focus_color; hook --focus-qa; rev573 antes/depois inspecionados (foco antes quase invisivel, depois legivel em 960/1280/ultrawide).\n")
    f.write("- 5.74 slider de volume tematizado (ThemeUI.style_slider): trilha carvao, preenchimento dourado, puxador losango; rev574 antes/depois inspecionados.\n")
    f.write("- Marco 5.75: EXE 876298344 sha256 315E729C...3092, APK 794328695 sha256 75A1A88E...5469; QA cidade 25/25 navegacao 29/29 expedicao 12/12 orfaos 0; autoteste 126/126 fonte e EXE all_passed no godot.log do perfil.\n")
    f.write("- 5.76 tema global V/HScrollBar + TooltipPanel/Label em install_theme (cinza padrao fora do baralho), foco nos botoes do topo do run via focus_ring, respiro Ato/Andar; rev576 antes/depois inspecionados; autoteste fonte all_passed pos-5.76.\n")
with open(r / "CHANGELOG_VISUAL.md", "a", encoding="utf-8", newline="") as f:
    f.write("\n## 5.73-5.76\n- Anel de foco de teclado dourado distinto do hover em todos os botoes tematizados e no topo do run.\n- Slider de volume no tema do jogo (trilha, preenchimento e puxador em losango).\n- Barras de rolagem e tooltips no tema global; rotulos Ato/Andar com respiro.\n- Marco 5.75 exportado e validado (QA 25/29/12, autoteste fonte+EXE).\n")
# normalize isolated profiles (only quality/reduced; keep other fields)
for pat in [r"build\VisualContinuous\perfil_isolado\**\save.json", r"build\VisualContinuous\testes\profile523\**\save.json", r"build\VisualContinuous\testes\profile523\**\settings.json"]:
    for fn in glob.glob(str(r / pat), recursive=True):
        if "selftest" in fn or "qa_" in fn:
            continue
        d = json.loads(pathlib.Path(fn).read_text(encoding="utf-8"))
        d["city_quality"] = "alto"; d["reduced_motion"] = False
        pathlib.Path(fn).write_text(json.dumps(d, ensure_ascii=False, indent=2), encoding="utf-8", newline="")
        print("normalizado", fn)
print("docs ok")
