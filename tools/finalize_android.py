"""Repair an export-template provider authority, zipalign, and re-sign a test APK.

Godot 4.7.2's legacy APK exporter rewrites both FileProvider and AndroidX
Startup authorities to the same .fileprovider value. Give Startup its own
authority. Android's compiled XML is edited structurally, not by byte replace.
"""
from pathlib import Path
import struct
import zipfile
import subprocess
import os
import copy

ROOT=Path(__file__).resolve().parents[1]
APK=Path(os.environ.get('JOHN_APK_PATH',str(ROOT.parent/'releases'/'ExperimentJohn-v0.13-Beta2'/'ExperimentJohn-Android.apk')))
TOOLS=Path('D:/CodexTools/playbridge-android/sdk/build-tools/36.0.0')
JAVA=Path('D:/CodexTools/RelocatedCaches-20261103/bronelab-android/jdk/jdk-21.0.12.1+1')
KEY=Path(os.environ.get('GODOT_ANDROID_KEYSTORE_RELEASE_PATH',str(Path.home()/'AppData/Roaming/Godot/keystores/debug.keystore')))
KEY_ALIAS=os.environ.get('GODOT_ANDROID_KEYSTORE_RELEASE_USER','androiddebugkey')
KEY_PASSWORD='env:GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD' if 'GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD' in os.environ else 'pass:android'

def length(data, offset, utf8):
    if utf8:
        first=data[offset]
        return ((((first&127)<<8)|data[offset+1]),offset+2) if first&128 else (first,offset+1)
    first=struct.unpack_from('<H',data,offset)[0]
    return ((((first&32767)<<16)|struct.unpack_from('<H',data,offset+2)[0]),offset+4) if first&32768 else (first,offset+2)

def encoded_length(value,utf8):
    if utf8:
        return bytes([(value>>8)|128,value&255]) if value>127 else bytes([value])
    return struct.pack('<HH',(value>>16)|32768,value&65535) if value>32767 else struct.pack('<H',value)

def fix_manifest(original):
    data=bytearray(original)
    chunks=[]
    pos=8
    while pos<len(data):
        kind,header,size=struct.unpack_from('<HHI',data,pos)
        if size<8 or pos+size>len(data):
            raise ValueError('Invalid XML chunk')
        chunks.append((pos,kind,header,size))
        pos+=size
    pool=next(c for c in chunks if c[1]==1)
    start,_,header,size=pool
    count,style_count,flags,string_start,style_start=struct.unpack_from('<IIIII',data,start+8)
    utf8=bool(flags&256)
    strings=[]
    for i in range(count):
        offset=struct.unpack_from('<I',data,start+header+i*4)[0]
        p=start+string_start+offset
        units,p=length(data,p,utf8)
        if utf8:
            size_bytes,p=length(data,p,True)
            strings.append(bytes(data[p:p+size_bytes]).decode('utf-8'))
        else:
            strings.append(bytes(data[p:p+units*2]).decode('utf-16-le'))
    startup_authority='org.experimentjohn.lab.androidx-startup'
    changed=False
    for offset,kind,_,_ in chunks:
        if kind!=0x102:
            continue
        element=struct.unpack_from('<I',data,offset+20)[0]
        if strings[element]!='provider':
            continue
        attr_start,attr_size,attr_count=struct.unpack_from('<HHH',data,offset+24)
        attrs={}
        for i in range(attr_count):
            at=offset+16+attr_start+i*attr_size
            name,raw=struct.unpack_from('<II',data,at+4)
            value_type=data[at+15]
            value=struct.unpack_from('<I',data,at+16)[0]
            text=strings[raw] if raw!=0xffffffff else (strings[value] if value_type==3 else '')
            attrs[strings[name]]=(at,text)
        if attrs.get('name',(-1,''))[1]=='androidx.startup.InitializationProvider':
            at,current=attrs['authorities']
            if current==startup_authority:
                return original,False
            if current!='org.experimentjohn.lab.fileprovider':
                raise ValueError('Unexpected Startup authority: '+current)
            strings.append(startup_authority)
            new_index=len(strings)-1
            struct.pack_into('<I',data,at+8,new_index)
            struct.pack_into('<I',data,at+16,new_index)
            changed=True
    if not changed:
        raise ValueError('AndroidX provider not found')
    offsets=[]
    string_data=bytearray()
    for text in strings:
        offsets.append(len(string_data))
        raw=text.encode('utf-8' if utf8 else 'utf-16-le')
        units=len(text.encode('utf-16-le'))//2
        string_data+=encoded_length(units,utf8)
        if utf8:
            string_data+=encoded_length(len(raw),True)
        string_data+=raw+(b'\0' if utf8 else b'\0\0')
    string_data+=b'\0'*((-len(string_data))%4)
    style_offsets=bytes(data[start+header+count*4:start+header+(count+style_count)*4])
    style_data=bytes(data[start+style_start:start+size]) if style_start else b''
    new_string_start=header+(len(strings)+style_count)*4
    new_style_start=new_string_start+len(string_data) if style_start else 0
    new_pool=bytearray(data[start:start+header])
    struct.pack_into('<IIIII',new_pool,8,len(strings),style_count,flags,new_string_start,new_style_start)
    for item in offsets:
        new_pool+=struct.pack('<I',item)
    new_pool+=style_offsets+string_data+style_data
    struct.pack_into('<I',new_pool,4,len(new_pool))
    result=data[:start]+new_pool+data[start+size:]
    struct.pack_into('<I',result,4,len(result))
    return bytes(result),True

with zipfile.ZipFile(APK) as z:
    manifest,changed=fix_manifest(z.read('AndroidManifest.xml'))
    missing_icon='res/mipmap-anydpi-v26/themed_icon.xml' not in z.namelist()
    changed=changed or missing_icon
    if changed:
        unsigned=APK.with_suffix('.unsigned.apk')
        with zipfile.ZipFile(unsigned,'w') as out:
            for info in z.infolist():
                if info.filename.startswith('META-INF/'):
                    continue
                payload=manifest if info.filename=='AndroidManifest.xml' else z.read(info)
                out.writestr(copy.copy(info),payload)
            if missing_icon:
                out.writestr('res/mipmap-anydpi-v26/themed_icon.xml',z.read('res/mipmap-anydpi-v26/icon.xml'),compress_type=zipfile.ZIP_DEFLATED)
if changed:
    aligned=APK.with_suffix('.aligned.apk')
    subprocess.run([str(TOOLS/'zipalign.exe'),'-P','16','-f','4',str(unsigned),str(aligned)],check=True)
    env=dict(os.environ,JAVA_HOME=str(JAVA))
    subprocess.run([str(JAVA/'bin/java.exe'),'-jar',str(TOOLS/'lib/apksigner.jar'),'sign','--ks',str(KEY),'--ks-pass',KEY_PASSWORD,'--ks-key-alias',KEY_ALIAS,str(aligned)],check=True,env=env)
    subprocess.run([str(JAVA/'bin/java.exe'),'-jar',str(TOOLS/'lib/apksigner.jar'),'verify','--verbose',str(aligned)],check=True,env=env)
    aligned.replace(APK)
    unsigned.unlink()
    idsig=aligned.with_suffix('.apk.idsig')
    if idsig.exists(): idsig.unlink()
    print('FIXED: AndroidX Startup has a unique provider authority; APK aligned and signature verified.')
else:
    print('Manifest already correct.')
stale_v4_signature=APK.with_suffix('.apk.idsig')
if stale_v4_signature.exists():
    stale_v4_signature.unlink()
