"""Original game-only synthesized effects, without recorded weapon sources."""
from pathlib import Path
import random,math,array,wave,json,hashlib
ROOT=Path(__file__).resolve().parents[1]
RATE=22050
TAU=math.tau
catalog=json.loads((ROOT/'audio/catalog.json').read_text(encoding='utf-8'))
sources={}
for number,(kind,duration) in enumerate([('sniper',.55),('blade_swing',.25),('blade_hit',.16),('bottle_break',.42),('fire',1.0)]):
 rng=random.Random(666+number);samples=[];low=0.0
 for i in range(int(RATE*duration)):
  t=i/RATE;noise=rng.uniform(-1,1);low+=.13*(noise-low)
  if kind=='sniper':
   sound=(noise*.58+math.sin(TAU*t*70)*.4)*math.exp(-t*22)
   sound+=noise*.16*math.exp(-t*7)
   if kind=='sniper' and t>.12:sound+=noise*.15*math.exp(-(t-.12)*17)
  elif kind=='blade_swing':sound=(noise-low)*math.sin(math.pi*t/duration)**2*.6
  elif kind=='blade_hit':sound=(low*.7+math.sin(t*TAU*180)*.2)*math.exp(-t*40)
  elif kind=='bottle_break':sound=(noise-low)*math.exp(-t*12)*(.3+.7*abs(math.sin(t*TAU*47)))
  else:sound=low*.75+noise*.04+(noise*.25 if rng.random()<.012 else 0)
  fade=min(1,i/100,(int(RATE*duration)-i)/120)
  samples.append(sound*fade)
 peak=max(abs(x) for x in samples) or 1
 data=array.array('h',(int(x/peak*.65*32767) for x in samples))
 filename=kind+'_0.wav';path=ROOT/'audio'/filename
 with wave.open(str(path),'wb') as out:out.setparams((1,2,RATE,0,'NONE',''));out.writeframes(data.tobytes())
 catalog[kind]=[filename]
 sources[kind]={'author':'Experiment John project','method':'Original deterministic procedural sound synthesis','file':filename,'sha256':hashlib.sha256(path.read_bytes()).hexdigest()}
(ROOT/'audio/catalog.json').write_text(json.dumps(catalog,indent=2),encoding='utf-8')
(ROOT/'audio/source/ArsenalDSP.json').write_text(json.dumps(sources,indent=2),encoding='utf-8')
print('Created five original arsenal effects.')
