import io
P = r"C:\Users\King\Downloads\Nocturne Covenant\01 Atual\p1_VISUAL_523"
def app(n,t):
    with io.open(P+"\\"+n,"a",encoding="utf-8",newline="\n") as f: f.write(t)
app("PROGRESSO_CONTINUO.md", "- 5.31 CONCLUIDA: hover menu/mapa + clique de no sonoros; QA expedicao 12/12 sem SCRIPT ERROR. Proxima 5.32 otimizacao.\n")
app("CHANGELOG_VISUAL.md", "- 5.31: integracao audiovisual - hover/selecao sonoros no menu e mapa (dedupe 70ms/3 vozes/volumes ja existiam); QA expedicao 12/12.\n")
s = io.open(P+"\\STATUS_ATUAL.md",encoding="utf-8").read()
s = s.replace("5.30 UI/menus CONCLUIDA + marco exportado; proxima 5.31 integracao audiovisual",
              "5.31 audiovisual CONCLUIDA; proxima 5.32 otimizacao/estabilidade")
s = s.replace("5.29 cenario/mapa; 5.30 menu/barras", "5.29 cenario/mapa; 5.30 menu/barras; 5.31 audiovisual")
s = s.replace("Proxima acao: 5.31 audiovisual (sincronia golpes/cartas/UI sem sobreposicao), 5.32 otimizacao/estabilidade, 5.33 revisao integral, re-auditoria 5.34+",
              "Proxima acao: 5.32 otimizacao/estabilidade/compatibilidade (benchmark vs 5.22, draw calls, vazamentos), 5.33 revisao integral, re-auditoria 5.34+")
io.open(P+"\\STATUS_ATUAL.md","w",encoding="utf-8",newline="\n").write(s)
print("docs531 ok")
