import io, os, json
root=r"C:\Users\King\Downloads\Nocturne Covenant\01 Atual\p1_VISUAL_523"
def app(name,text):
    with io.open(os.path.join(root,name),'a',encoding='utf-8',newline='') as f: f.write(text)
app('PROGRESSO_CONTINUO.md',"\n## 5.61 - Selo do resumo + derrota capturavel\n- Defeito real: SummarySeal existia (preload + SEAL_SIZE) mas nunca era instanciado; resumo dos tres desfechos sem identidade. Selo instanciado no topo do painel: coroa (vitoria), escudo rachado (retirada), lamina partida (derrota).\n- Hooks summary-defeat:/summary-retreat: criados; pendencia de evidencia da tela final de derrota resolvida. 8 capturas depois inspecionadas (folha + derrota/vitoria em tamanho real), extremos 960/ultrawide integros.\n- Observacao registrada sem alterar texto: corpo do resumo de derrota repete as linhas de avanco de ciclo da vitoria (decisao de texto/historia, fora do escopo visual).\n")
app('CHANGELOG_VISUAL.md',"\n- 5.61: selo heraldico do resumo instanciado nos tres desfechos; hooks summary-defeat/retreat.\n")
sp=os.path.join(root,'STATUS_ATUAL.md'); s=io.open(sp,encoding='utf-8').read()
s=s.replace('Fase atual: 5.60 concluida; proxima 5.61 backlog/re-auditoria','Fase atual: 5.61 concluida; proxima 5.62 backlog/re-auditoria')
s=s.replace('5.58 marco','5.58 marco; 5.59/5.60 extremos; 5.61 selo do resumo + derrota capturavel')
s=s.replace('captura de derrota nao alcanca tela final (timing do hook)','texto do resumo de derrota repete linhas da vitoria (decisao de texto)')
s=s.replace('5.61 backlog impacto','5.62 backlog impacto')
io.open(sp,'w',encoding='utf-8',newline='').write(s)
prof=os.path.join(root,'build','VisualContinuous','perfil_isolado','Godot','app_userdata','Nocturne Covenant')
for fn in ('save.json','settings.json'):
    fp=os.path.join(prof,fn)
    if os.path.exists(fp):
        d=json.load(io.open(fp,encoding='utf-8')); d['city_quality']='alto'; d['reduced_motion']=False
        json.dump(d,io.open(fp,'w',encoding='utf-8'),ensure_ascii=False,indent=1)
print('DOCS561 OK')
