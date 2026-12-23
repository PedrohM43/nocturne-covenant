import io, os, json
root=r"C:\Users\King\Downloads\Nocturne Covenant\01 Atual\p1_VISUAL_523"
def app(name,text):
    with io.open(os.path.join(root,name),'a',encoding='utf-8',newline='') as f: f.write(text)
app('PROGRESSO_CONTINUO.md',"\n## 5.59 - extremos de chefes/elites/menu/cidade assentados\n- 11 capturas antes/depois (boss960, boss2/elite2/battle/cathedral/town/menu ultrawide, elite/act2/tavern/menu 960) inspecionadas em folha e tamanho real (boss960, townultra).\n- Defeito real: captura QA padrao de combate no quadro 30 pegava a compra no meio (cartas de costas/de lado) em boss/elite/ato2/batalha. Timing padrao 30->90 em BattleView (casos especiais intactos); recaptura assentada, mao legivel, chefes legiveis nos extremos, cidade ultrawide integra sem bordas vazias.\n- Autoteste fonte apos a mudanca: ver testes/selftest559_fonte.log.\n")
app('CHANGELOG_VISUAL.md',"\n- 5.59: extremos chefes/elites/menu/cidade inspecionados; captura QA padrao de combate assentada (quadro 90).\n")
sp=os.path.join(root,'STATUS_ATUAL.md'); s=io.open(sp,encoding='utf-8').read()
s=s.replace('Fase atual: 5.58 MARCO pos-5.57 exportado; proxima 5.59 backlog/re-auditoria','Fase atual: 5.59 concluida; proxima 5.60 backlog/re-auditoria')
s=s.replace('- Marco 5.58 pos-5.57:','- 5.59 extremos chefes/elites/menu/cidade assentados (captura QA padrao quadro 90)\n- Marco 5.58 pos-5.57:')
s=s.replace('5.59 backlog impacto','5.60 backlog impacto')
io.open(sp,'w',encoding='utf-8',newline='').write(s)
prof=os.path.join(root,'build','VisualContinuous','perfil_isolado','Godot','app_userdata','Nocturne Covenant')
for fn in ('save.json','settings.json'):
    fp=os.path.join(prof,fn)
    if os.path.exists(fp):
        d=json.load(io.open(fp,encoding='utf-8')); d['city_quality']='alto'; d['reduced_motion']=False
        json.dump(d,io.open(fp,'w',encoding='utf-8'),ensure_ascii=False,indent=1)
print('DOCS559 OK')
