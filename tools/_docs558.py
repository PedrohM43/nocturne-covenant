import io, re, os, sys
p = r"C:\Users\King\Downloads\Nocturne Covenant\01 Atual\p1_VISUAL_523"
exe = sys.argv[1] if len(sys.argv) > 1 else "?"
apk = sys.argv[2] if len(sys.argv) > 2 else "?"
with io.open(p+r"\PROGRESSO_CONTINUO.md","a",encoding="utf-8",newline="") as f:
    f.write(f"""
## 5.57 re-auditoria abas/extremos/modais (2026-12-17)
- Capturas rev557_* antes/depois/depois2 inspecionadas (folha 13 + recompensa/town1/loja/pilha tamanho real): abas em 960, loja/mapa/fogueira/resumo/opcoes/ajuda/guia/pilha coesos.
- Defeitos reais: recompensa em 960 capturada antes do painel (frame 240 vencia o delay em FPS alto) e vazio morto sob o botao pular. Correcoes: hook QA da recompensa no frame 420 e conteudo do modal centrado na vertical; recaptura legivel e equilibrada.
- Proxima 5.58 marco / backlog impacto.

## Marco pos-5.57 / 5.58 (2026-12-17)
- EXE {exe}; APK {apk}.
- QA cidade/navegacao/expedicao e autoteste fonte/EXE registrados no log do marco.
- Proxima: 5.59 backlog impacto x exposicao/custo + re-auditoria periodica.
""")
with io.open(p+r"\CHANGELOG_VISUAL.md","a",encoding="utf-8",newline="") as f:
    f.write("- 5.57: recompensa assentada e centrada; abas/extremos/modais re-auditados coesos.\n- 5.58: marco pos-5.57 exportado com QA/autoteste.\n")
s = io.open(p+r"\STATUS_ATUAL.md",encoding="utf-8").read()
s = s.replace("5.56 CONCLUIDA (eventos/estados assentados); proxima 5.57 backlog/re-auditoria", "5.58 MARCO pos-5.57 exportado; proxima 5.59 backlog/re-auditoria")
s = s.replace("5.56 eventos/estados assentados", "5.56 eventos/estados assentados; 5.57 recompensa centrada; 5.58 marco")
s = s.replace("Proxima acao: 5.57 backlog", "Proxima acao: 5.59 backlog")
io.open(p+r"\STATUS_ATUAL.md","w",encoding="utf-8",newline="").write(s)
prof = p + r"\build\VisualContinuous\testes\profile523\Godot\app_userdata\Nocturne Covenant"
for fn in ("save.json","settings.json"):
    fp = os.path.join(prof, fn)
    if os.path.exists(fp):
        c = io.open(fp, encoding="utf-8").read()
        c = re.sub(r'"city_quality": "[a-z]+"', '"city_quality": "alto"', c)
        c = re.sub(r'"reduced_motion": (true|false)', '"reduced_motion": false', c)
        io.open(fp,"w",encoding="utf-8",newline="").write(c)
print("DOCS558 OK")
