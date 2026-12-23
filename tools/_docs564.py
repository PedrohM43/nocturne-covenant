import io, os, json
root=r"C:\Users\King\Downloads\Nocturne Covenant\01 Atual\p1_VISUAL_523"
def app(name,text):
    with io.open(os.path.join(root,name),'a',encoding='utf-8',newline='') as f: f.write(text)
app('PROGRESSO_CONTINUO.md',"\n## 5.64 - Pilhas/guia nos extremos + auditoria de preloads\n- 7 capturas inspecionadas (folha + guia em tamanho real): pilha de compra/descarte (vazia com estado honesto) e guia tatico legiveis em 960/1280/ultrawide, sem defeito novo; sem churn de codigo.\n- Auditoria de preloads const nao usados em scripts/: nenhum morto restante (o selo da 5.61 era o caso). ARCANE restante e acento funcional (escudo/ego), nao cabecalho.\n")
app('CHANGELOG_VISUAL.md',"\n- 5.64: pilhas/guia extremos re-auditados sem defeito; nenhum preload morto.\n")
sp=os.path.join(root,'STATUS_ATUAL.md'); s=io.open(sp,encoding='utf-8').read()
s=s.replace('Fase atual: 5.62 concluida; proxima 5.64 backlog/re-auditoria (5.63 marco)','Fase atual: 5.64 concluida; proxima 5.65 backlog/re-auditoria')
s=s.replace('5.62 baralho dourado','5.62 baralho dourado; 5.63 marco; 5.64 pilhas/guia sem defeito')
s=s.replace('5.64 backlog impacto','5.65 backlog impacto')
io.open(sp,'w',encoding='utf-8',newline='').write(s)
prof=os.path.join(root,'build','VisualContinuous','perfil_isolado','Godot','app_userdata','Nocturne Covenant')
for fn in ('save.json','settings.json'):
    fp=os.path.join(prof,fn)
    if os.path.exists(fp):
        d=json.load(io.open(fp,encoding='utf-8')); d['city_quality']='alto'; d['reduced_motion']=False
        json.dump(d,io.open(fp,'w',encoding='utf-8'),ensure_ascii=False,indent=1)
print('DOCS564 OK')
