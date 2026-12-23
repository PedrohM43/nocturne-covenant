import sys
sys.stdout.reconfigure(encoding='utf-8',errors='replace')
P=r"C:\Users\King\Downloads\Nocturne Covenant\01 Atual\p1_VISUAL_523"
def patch(rel,reps):
    fp=P+"\\"+rel
    t=open(fp,encoding="utf-8").read()
    for old,new in reps:
        n=t.count(old)
        print(rel,repr(old[:60]),n)
        assert n==1, (rel,old,n)
        t=t.replace(old,new)
    open(fp,"w",encoding="utf-8",newline="").write(t)
patch(r"scripts\ui\BattleView.gd",[
 ('var label_txt := ("WEAK! %d" % amount)','var label_txt := ("EXPOSTO! %d" % amount)'),
 ('_add_status_chip(srow, "vulnerable", "WEAK", UITokens.ACCENT_LIGHT)','_add_status_chip(srow, "vulnerable", "EXPOSTO", UITokens.ACCENT_LIGHT)'),
 ('"CURSE": return "MALDICAO"','"CURSE": return "MALDIÇÃO"'),
 ('quebrá-la causa WEAK! (+50% dano recebido','quebrá-la deixa o inimigo EXPOSTO (+50% de dano recebido'),
])
patch(r"scripts\core\GameState.gd",[
 ('save_issue = "O checkpoint da expedicao estava incompleto. Ele foi preservado no disco; a cidade continua disponivel."',
  'save_issue = "O checkpoint da expedição estava incompleto. Ele foi preservado no disco; a cidade continua disponível."'),
 ('save_issue = "O save principal estava %s. A ultima versao boa foi recuperada do backup."',
  'save_issue = "O save principal estava %s. A última versão boa foi recuperada do backup."'),
 ('save_issue = "Uma gravacao interrompida foi recuperada. O save principal foi restaurado."',
  'save_issue = "Uma gravação interrompida foi recuperada. O save principal foi restaurado."'),
 ('save_issue = "A expedicao salva estava incompleta e foi descartada. A cidade foi preservada."',
  'save_issue = "A expedição salva estava incompleta e foi descartada. A cidade foi preservada."'),
])
print("PATCH569 OK")
