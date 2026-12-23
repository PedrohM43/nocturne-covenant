import io, os, json
root=r"C:\Users\King\Downloads\Nocturne Covenant\01 Atual\p1_VISUAL_523"
def app(name,text):
    with io.open(os.path.join(root,name),'a',encoding='utf-8',newline='') as f: f.write(text)
app('PROGRESSO_CONTINUO.md',"\n## 5.60 - Personagens/subpaineis/interiores/mapa nos extremos\n- 14 capturas inspecionadas (folha + dialogo960/cartasultra/sera960 em tamanho real): subpaineis dialogo/encontro/potencial/cartas legiveis nos extremos, interiores forja/jardim/vigia integros, mapa ultrawide sem bordas vazias. charview e subpainel (nao personagem) - registrado para nao repetir a confusao.\n- Sem defeito real novo; nenhuma mudanca de codigo (nao inventar churn). Autoteste nao repetido sem mudanca de codigo; marco 5.58 segue a referencia exportada.\n")
app('CHANGELOG_VISUAL.md',"\n- 5.60: Personagens/subpaineis/interiores/mapa nos extremos inspecionados, sem defeito novo.\n")
sp=os.path.join(root,'STATUS_ATUAL.md'); s=io.open(sp,encoding='utf-8').read()
s=s.replace('Fase atual: 5.59 concluida; proxima 5.60 backlog/re-auditoria','Fase atual: 5.60 concluida; proxima 5.61 backlog/re-auditoria')
s=s.replace('- 5.59 extremos','- 5.60 Personagens/subpaineis/interiores/mapa extremos sem defeito novo\n- 5.59 extremos')
s=s.replace('5.60 backlog impacto','5.61 backlog impacto')
io.open(sp,'w',encoding='utf-8',newline='').write(s)
prof=os.path.join(root,'build','VisualContinuous','perfil_isolado','Godot','app_userdata','Nocturne Covenant')
for fn in ('save.json','settings.json'):
    fp=os.path.join(prof,fn)
    if os.path.exists(fp):
        d=json.load(io.open(fp,encoding='utf-8')); d['city_quality']='alto'; d['reduced_motion']=False
        json.dump(d,io.open(fp,'w',encoding='utf-8'),ensure_ascii=False,indent=1)
print('DOCS560 OK')
