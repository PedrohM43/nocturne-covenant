#!/usr/bin/env python3
# Lista os nomes das Supremas (ego_skill) para saber se cabem em 1 ou 2 linhas
# no rail de 148 px. Sem isso a decisao de altura do botao e chute.
import re
from pathlib import Path

s = Path("scripts/core/TownDB.gd").read_text(encoding="utf-8")
for blocos in re.finditer(r'"ego_skill"\s*:\s*\{(.*?)\n\t\t\}', s, re.S):
	trecho = blocos.group(1)
	m = re.search(r'"name"\s*:\s*"([^"]+)"', trecho)
	if m:
		print(len(m.group(1)), repr(m.group(1)))
print("--- todos os name de ego_skill (fallback regex solta) ---")
for m in re.finditer(r'ego_skill[^{]*\{(.{0,400}?)\}', s, re.S):
	n = re.search(r'"name"\s*:\s*"([^"]+)"', m.group(1))
	if n:
		print(len(n.group(1)), repr(n.group(1)))
