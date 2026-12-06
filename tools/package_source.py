"""Create a portable source archive without editor cache, logs or backup files."""
from pathlib import Path
import zipfile
import hashlib
import json
import shutil

project = Path(__file__).resolve().parents[1]
release = project.parent / 'releases' / 'ExperimentJohn-v0.12.2'
release.mkdir(parents=True, exist_ok=True)
archive = release / 'ExperimentJohn-Source.zip'
with zipfile.ZipFile(archive, 'w', compression=zipfile.ZIP_DEFLATED, compresslevel=7) as z:
    for path in sorted(project.rglob('*')):
        if not path.is_file() or '.godot' in path.parts or '__pycache__' in path.parts:
            continue
        if path.suffix in ['.log', '.blend1']:
            continue
        z.write(path, Path('experiment-john') / path.relative_to(project))
shutil.copyfile(project/'README.md',release/'README.md')
shutil.copyfile(project/'BEHAVIOR_RESEARCH.md',release/'BEHAVIOR_RESEARCH.md')
shutil.copyfile(project/'QA_REPORT.md',release/'QA_REPORT.md')
shutil.copyfile(project/'models/source/ExperimentJohn_InternalAnatomy.blend',release/'ExperimentJohn_InternalAnatomy.blend')
shutil.copyfile(project/'models/source/ExperimentJohn_Clay.blend',release/'ExperimentJohn_Clay.blend')
shutil.copyfile(project/'models/source/ExperimentJohn_Player.blend',release/'ExperimentJohn_Player.blend')
for name in ['Player.png','PlayerFall.png','PlayerScanner-Mobile.png','Yard.png','LookDown.png','LookDown-Crouched.png','FirstPerson.png','BlastDamage.png','BlastScanner-Mobile.png','Weapons.png','Aim-Pistol.png','Aim-Rifle.png','Aim-Shotgun.png','Aim-Mobile.png','AudioQA.wav','HeadTrauma.png','WoundFlow.png','TorsoCollapse.png','TraumaScanner-Mobile.png','HalloweenMenu.png','HalloweenMenu-Mobile.png','ExperimentSetup.png','ExperimentSetup-Mobile.png','NewArsenal.png','SniperScope.png','SniperScope-Mobile.png','MolotovFire.png']:
    path=project/'tests'/name
    if path.exists(): shutil.copyfile(path,release/name)
shutil.copyfile(project/'tests/ClayCut.png',release/'ClayCut.png')
for path in sorted((project/'tests').glob('Knife*.png')):
    shutil.copyfile(path,release/path.name)
for path in sorted((project/'tests').glob('JohnBurning-*.png')):
    shutil.copyfile(path,release/path.name)
shutil.copyfile(project/'FIRE_VFX_REFERENCES.md',release/'FIRE_VFX_REFERENCES.md')
shutil.copyfile(project/'UI_REFERENCES.md',release/'UI_REFERENCES.md')
for pattern in ['FieldMenu*.png','FieldMapSelect*.png','TrajectoryScanner*.png']:
    for path in sorted((project/'tests').glob(pattern)):
        shutil.copyfile(path,release/path.name)
shutil.copyfile(project/'THIRD_PARTY_NOTICES.md',release/'THIRD_PARTY_NOTICES.md')
shutil.copyfile(project/'models/source/Quaternius_UltimateGuns/License.txt',release/'Quaternius-License.txt')
shutil.copyfile(project/'models/source/Quaternius_UltimateGuns/provenance.json',release/'weapon-provenance.json')
audio_licenses=release/'Audio-Licenses'
audio_licenses.mkdir(exist_ok=True)
for filename in ['impact-sounds-License.txt','rpg-audio-License.txt','interface-sounds-License.txt','Voice-License.txt','provenance.json','voice-provenance.json','adaptations.json']:
    shutil.copyfile(project/'audio/source'/filename,audio_licenses/filename)
shutil.copyfile(project/'audio/source/ArsenalDSP.json',audio_licenses/'ArsenalDSP.json')
weapon_licenses=release/'Weapon-Licenses'
weapon_licenses.mkdir(exist_ok=True)
for filename in ['LICENSE.txt','provenance.json','adaptations.json']:
    shutil.copyfile(project/'models/source/ArsenalUpdate'/filename,weapon_licenses/filename)
files={}
for name in ['ExperimentJohn.exe','ExperimentJohn-Android.apk','ExperimentJohn-Source.zip','ExperimentJohn_InternalAnatomy.blend','ExperimentJohn_Clay.blend','ExperimentJohn_Player.blend']:
    path=release/name
    if path.exists():
        files[name]={'bytes':path.stat().st_size,'sha256':hashlib.file_digest(path.open('rb'),'sha256').hexdigest()}
(release/'build-manifest.json').write_text(json.dumps({'version':'0.12.2','engine':'Godot 4.7.2','models':'Blender 5.2.3','files':files},indent=2),encoding='utf-8')
print(json.dumps(files,indent=2))
