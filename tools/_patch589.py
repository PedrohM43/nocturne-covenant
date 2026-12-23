import io,sys
base=r"C:\Users\King\Downloads\Nocturne Covenant\01 Atual\p1_VISUAL_523"
pairs={
 r"\scripts\ui\MainMenu.gd":[
  ("presentes ganhos nas partidas","presentes ganhos nas incursões"),
  ("[b]Controles (PC e Android prontos):[/b]","[b]Controles:[/b]"),
 ],
 r"\scripts\ui\BattleView.gd":[
  ("consomem PA. Cartas com","consomem PA (Pontos de Ação). Cartas com"),
  ("consomem EP (0–7)","consomem EP (Pontos de Ego, 0–7)"),
 ],
}
for rel,ps in pairs.items():
    p=base+rel; t=io.open(p,encoding="utf-8").read()
    for a,b in ps:
        n=t.count(a)
        if n!=1: print("FAIL",rel,n,a); sys.exit(1)
        t=t.replace(a,b)
    io.open(p,"w",encoding="utf-8",newline="").write(t); print("OK",rel,len(ps))
