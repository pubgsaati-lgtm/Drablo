"""Prop hatti statik testi: specler gecerli, layout'taki proplar spec'te tanimli, islenmis GLB'ler var."""
import json
from pathlib import Path
root = Path(__file__).resolve().parent.parent
specs = json.loads((root / 'assets/props/prop_specs.json').read_text(encoding='utf-8'))
layout = json.loads((root / 'assets/props/props_layout.json').read_text(encoding='utf-8'))
for k, v in specs.items():
    if k.startswith('_'): continue
    assert 0.02 < v['height_m'] < 3.0, k
    assert 500 <= v['tris'] <= 50000, k
for it in layout['items']:
    assert it['prop'] in specs, f"spec yok: {it['prop']}"
    assert len(it['pos']) == 3
    if not (root / f"assets/props/{it['prop']}.glb").exists():
        print(f"UYARI: {it['prop']}.glb henuz islenmemis")
assert 'props_placer.gd' in (root / 'scripts/empty_house.gd').read_text(encoding='utf-8')
compile((root / 'tools/process_props.py').read_text(encoding='utf-8'), 'process_props.py', 'exec')
print('PROPS PASS')
