import io, os, json
root=r"C:\Users\King\Downloads\Nocturne Covenant\01 Atual\p1_VISUAL_523"
def app(name,text):
    with io.open(os.path.join(root,name),'a',encoding='utf-8',newline='') as f: f.write(text)
app('PROGRESSO_CONTINUO.md',"\n## 5.62 - Baralho/retirada/Ato 2 nos extremos\n- Hook deck: criado; 7 capturas antes/depois inspecionadas (folha + baralho em tamanho real). Retirada e modal do Ato 2 coesos sem correcao.\n- Defeito real: titulo e borda do modal do baralho e rotulo de reliquias da barra em azul generico (ARCANE) - dourados (ACCENT); acento arcano mantido so na borda pequena do tooltip de reliquia.\n")
app('CHANGELOG_VISUAL.md',"\n- 5.62: modal do baralho dourado; hook deck:; retirada/Ato 2 re-auditados.\n")
sp=os.path.join(root,'STATUS_ATUAL.md'); s=io.open(sp,encoding='utf-8').read()
s=s.replace('Fase atual: 5.61 concluida; proxima 5.62 backlog/re-auditoria','Fase atual: 5.62 concluida; proxima 5.64 backlog/re-auditoria (5.63 marco)')
s=s.replace('5.61 selo do resumo + derrota capturavel','5.61 selo do resumo; 5.62 baralho dourado')
s=s.replace('5.62 backlog impacto','5.64 backlog impacto')
io.open(sp,'w',encoding='utf-8',newline='').write(s)
prof=os.path.join(root,'build','VisualContinuous','perfil_isolado','Godot','app_userdata','Nocturne Covenant')
for fn in ('save.json','settings.json'):
    fp=os.path.join(prof,fn)
    if os.path.exists(fp):
        d=json.load(io.open(fp,encoding='utf-8')); d['city_quality']='alto'; d['reduced_motion']=False
        json.dump(d,io.open(fp,'w',encoding='utf-8'),ensure_ascii=False,indent=1)
print('DOCS562 OK')
