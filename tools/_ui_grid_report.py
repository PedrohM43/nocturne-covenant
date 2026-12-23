#!/usr/bin/env python3
# Lista os espacamentos fora da grade de 4 com arquivo e linha, para corrigir
# so o que o auditor conta (offset_*, content_margin_*, separation).
import re
import sys
from pathlib import Path

pat = re.compile(r"(offset_(?:left|right|top|bottom)|content_margin_(?:left|right|top|bottom)|separation)\s*(?:=|\+=|-=)\s*(-?\d+(?:\.\d+)?)")
pat2 = re.compile(r"(?:offset_(?:left|right|top|bottom)|separation)\",\s*(-?\d+)")

for arq in sys.argv[1:]:
	p = Path(arq)
	linhas = p.read_text(encoding="utf-8").splitlines()
	for i, linha in enumerate(linhas, 1):
		for m in pat.finditer(linha):
			v = float(m.group(2))
			if abs(v) % 4 != 0:
				print(f"{arq}:{i}: {m.group(1)}={m.group(2)}  |  {linha.strip()}")
		for m in pat2.finditer(linha):
			v = float(m.group(1))
			if abs(v) % 4 != 0:
				print(f"{arq}:{i}: {m.group(0)}  |  {linha.strip()}")
