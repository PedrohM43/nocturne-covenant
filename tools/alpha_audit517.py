#!/usr/bin/env python3
"""Auditoria de canal alpha dos quadros de personagens (Fase 5.15.1).
Detecta: componentes desconectados suspeitos, linhas horizontais residuais,
pixels isolados, recortes nas extremidades, halos e saltos de bbox/centro
entre quadros vizinhos da mesma sequencia. NAO remove nada automaticamente:
gera relatorio JSON/CSV para validacao visual.
Uso: alpha_audit517.py <raiz_motion> <saida.json>
"""
import sys, json, pathlib
import numpy as np
from PIL import Image
from scipy import ndimage

def analyze(path):
    im = Image.open(path).convert('RGBA')
    a = np.array(im)[:, :, 3]
    mask = a > 80
    lab, n = ndimage.label(mask)
    comps = []
    if n:
        sizes = ndimage.sum(mask, lab, range(1, n + 1))
        objs = ndimage.find_objects(lab)
        main = int(np.argmax(sizes)) + 1
        for i, (sl, sz) in enumerate(zip(objs, sizes), start=1):
            h = sl[0].stop - sl[0].start; w = sl[1].stop - sl[1].start
            comps.append({'id': i, 'area': int(sz), 'x': int(sl[1].start), 'y': int(sl[0].start),
                          'w': int(w), 'h': int(h), 'main': i == main})
    main_area = max([c['area'] for c in comps], default=0)
    suspects = []
    for c in comps:
        if c['main']:
            continue
        reasons = []
        if c['w'] >= 120 and c['h'] <= 24:
            reasons.append('linha_horizontal_residual')
        if c['area'] <= 40:
            reasons.append('pixels_isolados')
        if c['area'] < 0.02 * main_area and c['y'] < 0.25 * a.shape[0]:
            reasons.append('componente_desconectado_topo')
        if reasons:
            suspects.append({**c, 'reasons': reasons})
    ys, xs = np.where(mask)
    bbox = None; center = None
    if len(xs):
        bbox = [int(xs.min()), int(ys.min()), int(xs.max()), int(ys.max())]
        center = [float(xs.mean()), float(ys.mean())]
    edge_touch = bool(mask[0].any() or mask[-1].any() or mask[:, 0].any() or mask[:, -1].any())
    # halo: pixels semitransparentes (8<alpha<=80) muito alem da silhueta
    semi = (a > 8) & (a <= 80)
    halo_ratio = float(semi.sum()) / max(1, int(mask.sum()))
    return {'file': str(path), 'size': list(im.size), 'components': n,
            'main_area': int(main_area), 'suspects': suspects, 'bbox': bbox,
            'center': center, 'edge_touch': edge_touch,
            'halo_ratio': round(halo_ratio, 4)}

def main():
    root = pathlib.Path(sys.argv[1]); out = pathlib.Path(sys.argv[2])
    files = sorted(root.rglob('*.webp')) + sorted(root.rglob('*.png'))
    files = [f for f in files if not f.name.endswith('.import')]
    results = []
    prev = {}
    for f in files:
        r = analyze(f)
        key = str(f.parent)
        if key in prev and r['bbox'] and prev[key]['bbox']:
            dh = abs((r['bbox'][3] - r['bbox'][1]) - (prev[key]['bbox'][3] - prev[key]['bbox'][1]))
            dc = abs(r['center'][0] - prev[key]['center'][0]) if r['center'] and prev[key]['center'] else 0
            r['bbox_height_jump'] = int(dh); r['center_x_jump'] = round(float(dc), 1)
        prev[key] = r
        results.append(r)
    out.write_text(json.dumps(results, indent=1), encoding='utf-8')
    flagged = [r for r in results if r['suspects'] or r.get('bbox_height_jump', 0) > 60]
    print(f"arquivos={len(results)} sinalizados={len(flagged)}")
    for r in flagged:
        print(r['file'], 'suspects=', [(s['x'], s['y'], s['w'], s['h'], s['reasons']) for s in r['suspects']],
              'hjump=', r.get('bbox_height_jump'))

if __name__ == '__main__':
    main()
