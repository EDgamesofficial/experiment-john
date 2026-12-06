"""Download Quaternius' CC0 game-art meshes from the author's public folder.

Only data is downloaded. Blender conversion runs with embedded scripts disabled.
"""
from pathlib import Path
import urllib.request
import hashlib
import json
from concurrent.futures import ThreadPoolExecutor

ROOT=Path(__file__).resolve().parents[1]
OUT=ROOT/'models/source/Quaternius_UltimateGuns'
OUT.mkdir(exist_ok=True)
FILES={
 'Pistol_1.blend':'1uNges1FjC5ezIja_9mGDPD_0miDtXRh_',
 'AssaultRifle2_1.blend':'1rK8s_qjUk0ovltVKijcxUe3KtL6rcxCc',
 'Shotgun_1.blend':'1727ij1mrTob74WfsR0K5r9YIEDt2Rxni',
 'License.txt':'13L56XcV3IlLxMUqoDyqvcYVEfe0y_sie',
}
def fetch(item):
 name,ident=item
 url='https://drive.usercontent.google.com/download?id='+ident+'&export=download&confirm=t'
 request=urllib.request.Request(url,headers={'User-Agent':'Mozilla/5.0'})
 payload=urllib.request.urlopen(request,timeout=60).read()
 if name.endswith('.blend'):
  assert payload.startswith(b'BLENDER') or payload.startswith(b'\x1f\x8b'), 'Not a Blender file: '+name
 else: assert b'CC0' in payload or b'Creative Commons' in payload
 (OUT/name).write_bytes(payload)
 return name,{'source_url':url,'bytes':len(payload),'sha256':hashlib.sha256(payload).hexdigest()}
with ThreadPoolExecutor(max_workers=4) as pool:
 files=dict(pool.map(fetch,FILES.items()))
(OUT/'provenance.json').write_text(json.dumps({
 'author':'Quaternius','pack':'Ultimate Guns Pack','license':'CC0-1.0',
 'page':'https://quaternius.com/packs/ultimategun.html',
 'author_download_folder':'https://drive.google.com/drive/folders/12V-mHNB6bnW2WzgpJfRBQd-TG4pOO3yx',
 'files':files},indent=2),encoding='utf-8')
for name,info in files.items():print(name,info['bytes'],info['sha256'])
