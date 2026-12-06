"""Fetch CC0 Kenney recordings; keep original archives and provenance."""
from pathlib import Path
from concurrent.futures import ThreadPoolExecutor
import urllib.request,zipfile,io,hashlib,json
ROOT=Path(__file__).resolve().parents[1]
OUT=ROOT/'audio/source';OUT.mkdir(parents=True,exist_ok=True)
(OUT/'.gdignore').touch()
PACKS={
 'impact-sounds':'https://kenney.nl/media/pages/assets/impact-sounds/87b4ddecda-1677589768/kenney_impact-sounds.zip',
 'rpg-audio':'https://kenney.nl/media/pages/assets/rpg-audio/8e99002d76-1677590336/kenney_rpg-audio.zip',
 'interface-sounds':'https://kenney.nl/media/pages/assets/interface-sounds/fa43c1dd4d-1677589452/kenney_interface-sounds.zip',
}
def fetch(item):
 name,url=item
 url='https://kenney.nl/download-link/'+('assets/'+name).encode().hex()
 p=OUT/(name+'.zip')
 if p.exists():data=p.read_bytes()
 else:
  # The author's download button now requests a fresh, public signed URL.
  endpoint='https://kenney.nl/download-link/'+('assets/'+name).encode().hex()
  req=urllib.request.Request(endpoint,headers={'Referer':'https://kenney.nl/assets/'+name,'Accept':'application/json'})
  signed=json.loads(urllib.request.urlopen(req,timeout=30).read())['url']
  assert signed.startswith('https://kenney.nl/download/')
  data=urllib.request.urlopen(signed,timeout=60).read()
  url=endpoint
 with zipfile.ZipFile(io.BytesIO(data)) as z:
  assert z.testzip() is None
  files=z.namelist()
  license_name=next(n for n in files if 'license' in n.lower() and n.lower().endswith('.txt'))
  license_data=z.read(license_name)
  assert b'CC0' in license_data
  (OUT/(name+'-License.txt')).write_bytes(license_data)
 p.write_bytes(data)
 return name,{'author':'Kenney','page':'https://kenney.nl/assets/'+name,'url':url,'license':'CC0-1.0','sha256':hashlib.sha256(data).hexdigest(),'bytes':len(data),'files':files}
packs=dict(ThreadPoolExecutor(4).map(fetch,PACKS.items()))
(OUT/'provenance.json').write_text(json.dumps(packs,indent=2),encoding='utf-8')
for name,meta in packs.items():
 print(name,meta['bytes'])
 print('\n'.join(n for n in meta['files'] if n.lower().endswith(('.ogg','.wav'))))
