import io,sys
base=r"C:\Users\King\Downloads\Nocturne Covenant\01 Atual\p1_VISUAL_523"
pairs={
 r"\scripts\core\GameState.gd":[
  ('"reason": "json invalido"','"reason": "ilegível"'),
  ('"reason": "versao %d" % versao','"reason": "de uma versão desconhecida (%d)" % versao'),
  ('return "cycle invalido"','return "com o ciclo inválido"'),
  ('return "relations ausente"','return "sem os vínculos"'),
  ('return "relations de %s invalida" % cid','return "com os vínculos de %s inválidos" % cid'),
  ('return "relations de %s sem numeros" % cid','return "com os vínculos de %s sem números" % cid'),
  ('return "buildings invalido"','return "com as construções inválidas"'),
  ('return "gifts invalido"','return "com os presentes inválidos"'),
  ('return "selected_squad invalido"','return "com o esquadrão selecionado inválido"'),
  ('return "run invalido"','return "com a expedição inválida"'),
  ('return "mapa da expedicao invalido"','return "com o mapa da expedição inválido"'),
  ('return "baralho da expedicao invalido"','return "com o baralho da expedição inválido"'),
  ('return "no da expedicao invalido"','return "com o nó da expedição inválido"'),
  ('String(main.get("reason", "invalido"))','String(main.get("reason", "inválido"))'),
 ],
 r"\scripts\core\TownDB.gd":[
  ('"role": "Dano Físico & Execução"','"role": "Dano Físico e Execução"'),
  ('"role": "Magia Sombria & Compra"','"role": "Magia Sombria e Compra"'),
  ('"role": "Escudo & Controle de Estresse"','"role": "Escudo e Controle de Estresse"'),
  ('"role": "Combos Custo 0 & Corrosão"','"role": "Combos Custo 0 e Corrosão"'),
 ],
}
for rel,ps in pairs.items():
    p=base+rel
    t=io.open(p,encoding="utf-8").read()
    for a,b in ps:
        n=t.count(a)
        if n!=1: print("FAIL",rel,n,a); sys.exit(1)
        t=t.replace(a,b)
    io.open(p,"w",encoding="utf-8",newline="").write(t)
    print("OK",rel,len(ps))
