"""Prepare licensed Foley, real nonverbal vocals and original stylized DSP SFX."""
from pathlib import Path
import wave,math,random,array,zipfile,json,urllib.request,hashlib,io
ROOT=Path(__file__).resolve().parents[1];OUT=ROOT/'audio';SRC=OUT/'source'
OUT.mkdir(exist_ok=True);SRC.mkdir(exist_ok=True)
RATE=22050;catalog={};origins={}
def extracted(group,pack,names):
 paths=[]
 with zipfile.ZipFile(SRC/(pack+'.zip')) as z:
  for i,name in enumerate(names):
   target=f'{group}_{i}.ogg';(OUT/target).write_bytes(z.read('Audio/'+name+'.ogg'));paths.append(target)
 catalog[group]=paths
 origins[group]={'pack':pack,'originals':names}
for group,prefix in [('step_concrete','footstep_concrete'),('step_wood','footstep_wood'),('step_metal','impactMetal_light'),('impact_body','impactSoft_heavy'),('impact_wood','impactWood_medium'),('impact_metal','impactMetal_medium'),('impact_stone','impactMining'),('impact_rubber','impactSoft_medium')]:
 extracted(group,'impact-sounds',[prefix+f'_{i:03}' for i in range(3)])
for group,names in [('equip',['beltHandle1','cloth1']),('grab',['handleSmallLeather','cloth2']),('reload',['metalLatch','metalClick']),('grenade_pin',['metalClick'])]:
 extracted(group,'rpg-audio',names)
for group,names in [('ui',['click_001','click_002']),('scan_open',['open_001']),('scan_close',['close_001']),('restore',['confirmation_001'])]:
 extracted(group,'interface-sounds',names)

def wav(group,samples,variant=0,peak=.72):
 data=list(samples);n=len(data);maximum=max(abs(v) for v in data) or 1
 data=[v/maximum*peak*min(1,i/110,(n-1-i)/200) for i,v in enumerate(data)]
 pcm=array.array('h',(int(max(-1,min(1,v))*32767) for v in data))
 name=f'{group}_{variant}.wav'
 with wave.open(str(OUT/name),'wb') as w:w.setparams((1,2,RATE,0,'NONE',''));w.writeframes(pcm.tobytes())
 catalog.setdefault(group,[]).append(name)

voice=SRC/'death-pain-grunts.wav'
url='https://opengameart.org/sites/default/files/death%20pain%20grunts.wav'
if not voice.exists():voice.write_bytes(urllib.request.urlopen(url,timeout=60).read())
with wave.open(str(voice),'rb') as w:
 assert w.getsampwidth()==2
 rate=w.getframerate();channels=w.getnchannels();pcm=array.array('h',w.readframes(w.getnframes()))
mono=[sum(pcm[i:i+channels])/channels/32768 for i in range(0,len(pcm),channels)]
window=int(rate*.02);envelope=[max(abs(v) for v in mono[i:i+window]) for i in range(0,len(mono),window)]
threshold=max(envelope)*.055;segments=[];start=None;quiet=0
for i,level in enumerate(envelope+[0]*20):
 if level>threshold:
  if start is None:start=max(0,(i-2)*window)
  quiet=0
 elif start is not None:
  quiet+=1
  if quiet>=8:
   end=min(len(mono),(i-5)*window)
   if (end-start)/rate>.20:segments.append((start,end))
   start=None
assert len(segments)>=3
used=[]
for variant,(start,end) in enumerate(segments[:5]):
 end=min(end,start+int(rate*1.4))
 samples=[mono[start+min(end-start-1,int(i*rate/RATE))] for i in range(int((end-start)*RATE/rate))]
 wav('pain',samples,variant,.65);used.append({'start_s':start/rate,'end_s':end/rate})
(SRC/'voice-provenance.json').write_text(json.dumps({'author':'thebardofblasphemy','page':'https://opengameart.org/content/grunts-male-death-and-pain','url':url,'license':'CC0-1.0','sha256':hashlib.sha256(voice.read_bytes()).hexdigest(),'cuts':used},indent=2),encoding='utf-8')
(SRC/'Voice-License.txt').write_text('grunts of male death and pain by thebardofblasphemy\nCC0 1.0 Universal\nhttps://opengameart.org/content/grunts-male-death-and-pain\nhttps://creativecommons.org/publicdomain/zero/1.0/\nAdaptation: silence trimming, short cuts, mono 22050 Hz, gain and fades.\n',encoding='utf-8')
origins['pain']={'author':'thebardofblasphemy','license':'CC0-1.0','page':'https://opengameart.org/content/grunts-male-death-and-pain','cuts':used}
print('VOICE CUTS',used)

# Breathing is stylized sound design, not a clinical recording or diagnosis.
for group,duration in [('breath',1.65),('wheeze',1.65),('gasp',.65),('jump',.28),('throw',.28),('body_slide',.4),('empty',.09),('aim_in',.16),('aim_out',.14),('grenade_bounce',.18),('case',.22),('hit_stone',.16),('hit_metal',.22),('hit_wood',.16),('hit_body',.12),('pistol',.30),('ak44',.25),('shotgun',.65),('blast',1.5),('ambient_lab',4.0),('ambient_yard',4.0)]:
 for variant in range(2 if group in ['breath','wheeze','gasp','hit_body'] else 1):
  rng=random.Random(731+len(group)*31+variant);low=0;slow=0;data=[]
  for i in range(int(RATE*duration)):
   t=i/RATE;u=t/duration;noise=rng.uniform(-1,1);low+=.13*(noise-low);slow+=.008*(noise-slow)
   if group in ['breath','wheeze','gasp']:
    env=max(0,math.sin(math.pi*u))**1.3*(.7+.3*math.sin(t*8))
    value=(low*.9+(noise-low)*.1)*env
    if group=='wheeze':value=(value*.8+math.sin(math.tau*(510+variant*90)*t+3*math.sin(t*11))*.065*env)*(1+.2*math.sin(t*41))
   elif group.startswith('ambient'):
    value=slow*.5+math.sin(math.tau*48*t)*.006+math.sin(math.tau*96*t)*.003 if group=='ambient_lab' else low*.08*(.6+.2*math.sin(t*math.pi/2))
   elif group in ['pistol','ak44','shotgun','blast']:
    tail={'pistol':22,'ak44':29,'shotgun':9,'blast':4}[group];bass=55 if group=='blast' else 115
    value=(low*.8+noise*.28+math.sin(math.tau*bass*t)*.38)*math.exp(-t*tail)
    if group=='blast':value+=slow*2.5*math.exp(-t*2)
   elif group in ['empty','grenade_bounce','case','hit_metal']:
    value=(math.sin(t*math.tau*1600)+.5*math.sin(t*math.tau*2370)+noise*.25)*math.exp(-t*(26 if group=='case' else 42))
   elif group in ['hit_stone','hit_wood','hit_body']:
    value=(low+math.sin(math.tau*(95 if group=='hit_body' else 190)*t)*.4)*math.exp(-t*36)
   else:value=low*max(0,math.sin(math.pi*u))**1.5
   data.append(value)
  wav(group,data,variant,.22 if group.startswith('ambient') else .65)
  origins[group]={'kind':'original procedural audio','generator':'tools/make_audio.py'}
(OUT/'catalog.json').write_text(json.dumps(catalog,indent=2),encoding='utf-8')
(SRC/'adaptations.json').write_text(json.dumps(origins,indent=2),encoding='utf-8')
print('AUDIO BANK',len(catalog),'groups',sum(map(len,catalog.values())),'files')
