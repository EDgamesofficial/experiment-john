"""Download publicly licensed art as data; retain original pages and hashes."""
from pathlib import Path
from concurrent.futures import ThreadPoolExecutor
import urllib.request,re,json,hashlib,zipfile,io

ROOT=Path(__file__).resolve().parents[1]
OUT=ROOT/'models/source/ArsenalUpdate'
OUT.mkdir(parents=True,exist_ok=True)
MODELS=[('sniper','lpvx546Djt','CreativeTrio'),('molotov','jsmWZYqVlM','CreativeTrio'),('machete','SMBU5kBYtZ','CreativeTrio'),('kitchen_knife','deYbqWPM0f','MilkAndBanana'),('throwing_knife','a2avVUVeYD','CreativeTrio')]
def fetch(url):
 return urllib.request.urlopen(urllib.request.Request(url,headers={'User-Agent':'Mozilla/5.0'}),timeout=75).read()
def record(name,page,url,data,author):
 path=OUT/name;path.write_bytes(data)
 return name,dict(page=page,download=url,author=author,license='CC0-1.0',bytes=len(data),sha256=hashlib.sha256(data).hexdigest())
def poly(entry):
 name,ident,author=entry;page='https://poly.pizza/m/'+ident
 html=fetch(page).decode('utf-8')
 assert 'CC0' in html and author in html,'Unverified license or author: '+page
 (OUT/(name+'-page.html')).write_text(html,encoding='utf-8')
 model=json.JSONDecoder().raw_decode(html.split('window.__SERVER_APP_STATE__ =',1)[1].lstrip())[0]['initialData']['model']
 urls=re.findall(r'https://static\.poly\.pizza/[\w-]+\.glb',html)
 assert urls,'No public GLB URL'
 url=urls[0];data=fetch(url);assert data[:4]==b'glTF'
 print(name,len(data),model.get('Tris'))
 return record(name+'.glb',page,url,data,author)
def scalpel():
 page='https://www.innerscene.com/tools/library/3d-parts/scalpel-set-31709647'
 html=fetch(page);assert b'CC0' in html
 (OUT/'scalpel-page.html').write_bytes(html)
 url='https://www.innerscene.com/api/library/scalpel-set-31709647/download'
 data=fetch(url);assert data[:4]==b'glTF'
 print('scalpel',len(data))
 return record('scalpel-set.glb',page,url,data,'Innerscene')
with ThreadPoolExecutor(max_workers=4) as pool:
 futures=[pool.submit(poly,e) for e in MODELS]+[pool.submit(scalpel)]
 files=dict(f.result() for f in futures)
(OUT/'provenance.json').write_text(json.dumps({'download_date':'2026-11-02','license':'CC0-1.0','files':files},indent=2),encoding='utf-8')
(OUT/'LICENSE.txt').write_text('All six original downloads are declared CC0 1.0 by their source pages.\nhttps://creativecommons.org/publicdomain/zero/1.0/\nAuthors and exact sources: provenance.json. Saved source pages accompany the original files.\n',encoding='utf-8')
print('All six downloads verified and saved.')
