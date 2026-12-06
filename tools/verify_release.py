"""Verify the distributable APK and its update identity without reading private keys."""
from pathlib import Path
import subprocess,os,zipfile,tempfile,shutil,re,struct,json
ROOT=Path(__file__).resolve().parents[1]
KIT=ROOT.parent/'Публикация/ExperimentJohn-0.12.2'
APK=KIT/'ExperimentJohn-Android-0.12.2.apk'
OLD=ROOT.parent/'Публикация/ExperimentJohn-0.11.666/ExperimentJohn-Android-0.11.666.apk'
TOOLS=Path('D:/CodexTools/playbridge-android/sdk/build-tools/36.0.0')
JAVA=Path('D:/CodexTools/RelocatedCaches-20261103/bronelab-android/jdk/jdk-21.0.12.1+1/bin/java.exe')
lines=[]
def run(args):
 p=subprocess.run([str(a) for a in args],capture_output=True,text=True,encoding='utf-8',errors='replace',timeout=120)
 assert p.returncode==0,p.stdout+p.stderr
 return p.stdout
folder=Path(tempfile.mkdtemp(prefix='john-release-check-',dir='D:/CodexTools'))
try:
 current=folder/'current.apk';previous=folder/'previous.apk'
 shutil.copyfile(APK,current);shutil.copyfile(OLD,previous)
 badging=run([TOOLS/'aapt.exe','dump','badging',current])
 assert "versionCode='18'" in badging and "versionName='0.12.2'" in badging
 assert "name='org.experimentjohn.lab'" in badging
 assert 'application-debuggable' not in badging
 lines.append('PASS: release manifest, package org.experimentjohn.lab, version 0.12.2 / 18, not debuggable')
 certs=run([JAVA,'-jar',TOOLS/'lib/apksigner.jar','verify','--verbose','--print-certs',current])
 oldcerts=run([JAVA,'-jar',TOOLS/'lib/apksigner.jar','verify','--print-certs',previous])
 digest=lambda s:re.search(r'certificate SHA-256 digest: (\w+)',s).group(1)
 assert digest(certs)==digest(oldcerts)
 assert 'CN=Experiment John' in certs
 lines.append('PASS: v2/v3 signature verified; same permanent signer as public 0.11.666')
 lines.append('Signer certificate SHA-256: '+digest(certs))
 run([TOOLS/'zipalign.exe','-c','-P','16','4',current])
 lines.append('PASS: ZIP alignment including 16 KB native-library alignment')
 with zipfile.ZipFile(APK) as z:
  assert z.testzip() is None
  names=z.namelist()
  assert not any('desert' in n.lower() for n in names)
  for name in ['pistol','ak44','shotgun','grenade','sniper','machete','scalpel','kitchen_knife','molotov','throwing_knife']:
   assert 'assets/models/'+name+'.glb.import' in names,name
  for name in ['sniper','blade_swing','blade_hit','bottle_break','fire']:
   assert 'assets/audio/'+name+'_0.wav.import' in names,name
  assert 'assets/scripts/clay_skin.gdc' in names
  assert 'assets/scripts/thrown_weapon.gdc' in names
  assert 'assets/scripts/fire_patch.gdc' in names
  assert 'assets/scripts/burn_state.gdc' in names
  assert 'assets/scripts/extra_map.gdc' in names
  assert 'assets/scripts/map_catalog.gdc' in names
  for i in range(5): assert 'assets/assets/menu/map-'+str(i)+'.png.import' in names
  assert not any('/source/' in n or n.endswith(('.keystore','.jks','.blend')) for n in names)
 lines.append('PASS: APK CRC, ten weapon models, five new audio groups, geometric skin and projectile scripts; no cancelled weapon or private/source files')
 for path in (KIT/'Скриншоты-планшет').glob('*.png'):
  assert struct.unpack('>II',path.read_bytes()[16:24])==(1920,1080)
 lines.append('PASS: tablet screenshot dimensions 1920 x 1080')
 for name in ['field_update-pc-v012.log','field_update-mobile-v012.log','menu_setup-pc-v012.log','menu_setup-mobile-v012.log','halloween_and_jump-pc-v012.log','halloween_and_jump-mobile-v012.log','player_survival-pc-v012.log','fall_damage-pc-v012.log','audio_and_aim-pc-v012.log','audio_and_aim-mobile-v012.log','arsenal_update-pc-v012.log','arsenal_update-mobile-v012.log']:
  value=(ROOT/name).read_text(encoding='utf-8')
  assert not re.search(r'ERROR|WARNING|FAIL:',value),name
  lines.append('PASS: '+name+' ('+str(len(re.findall(r'^PASS:',value,re.M)))+' checks)')
 lines.append('Hardware limitation: no real Android device was connected for runtime testing.')
 (ROOT/'verify-release-v012.log').write_text('\n'.join(lines)+'\n',encoding='utf-8')
 print('\n'.join(lines))
finally:
 for path in folder.iterdir(): path.unlink()
 folder.rmdir()
