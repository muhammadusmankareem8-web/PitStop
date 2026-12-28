"""Assemble an offline ZIP, reading only listed files. No uploads or changes to source."""
from pathlib import Path
import json,sys,re,zipfile,datetime
base=Path(__file__).resolve().parent
def make(src, dest, firebase=False):
    apk=src/'build/app/outputs/flutter-apk/app-debug.apk'
    if not apk.is_file():raise ValueError('Missing APK: '+str(apk))
    with zipfile.ZipFile(apk) as z:
        if not {'AndroidManifest.xml','classes.dex'}<=set(z.namelist()):raise ValueError('Unexpected APK structure.')
    client=['lib/firebase_options.dart','android/app/google-services.json']
    if firebase:
        config=json.loads((src/client[1]).read_text(encoding='utf-8-sig'))
        if config['project_info']['project_id']!='pitstop1-5875f' or 'pitstop1-5875f' not in (src/client[0]).read_text():
            raise ValueError('Firebase project mismatch.')
    if 'pit-stop-backend.vercel.app' not in (src/'lib/pit_online.dart').read_text(encoding='utf8'):
        raise ValueError('Expected the PitStop online project.')
    files={}
    for rel in (base/'CONTENTS.txt').read_text().splitlines()+['CONTENTS.txt']:
        p=base/rel
        if rel.startswith('pitstop1/'):
            part=rel[9:]
            if part.startswith('lib/') and part.endswith('.dart') or part=='pubspec.yaml':p=src/part
        files[rel]=p
    if (src/'pubspec.lock').is_file():files['pitstop1/pubspec.lock']=src/'pubspec.lock'
    if firebase:
        for f in client: files['pitstop1/'+f]=src/f
    for rel,p in files.items():
        if not p.is_file() or p.is_symlink():raise ValueError('Missing or linked file: '+str(p))
        if p.suffix in ('.dart','.yaml','.lock','.json','.py'):
            t=p.read_text(encoding='utf-8-sig')
            if re.search(r'BEGIN [A-Z ]*PRIVATE KEY|AQ\.[\w-]{20}|(?:GEMINI_API_KEY|client_secret)\s*[:=]\s*["\x27]?[A-Za-z0-9_-]{16}',t) or (re.search(r'AIza[\w-]{20}',t) and rel not in ['pitstop1/'+c for c in client]):
                raise ValueError('Check potential secret in '+rel)
    with zipfile.ZipFile(dest,'x',zipfile.ZIP_DEFLATED) as z:
        for rel,p in files.items():z.write(p,'PitStop/'+rel)
        z.write(apk,'PitStop/APK/app-debug.apk',compress_type=zipfile.ZIP_STORED)
    with zipfile.ZipFile(dest) as z:
        if z.testzip():raise ValueError('Archive failed verification.')
if __name__=='__main__':
    try:
        src=Path(sys.argv[1]) if len(sys.argv)>1 else Path(r'E:\PitStop-AI\pitstop1')
        out=base.parent/('PitStop-Team-With-APK-'+datetime.datetime.now().strftime('%Y%m%d-%H%M%S')+'.zip')
        print('Source:',src,'\nOutput:',out)
        print('For trusted developers only: also include the two Firebase CLIENT config files?')
        answer=input('Type YES for client config, or press Enter for templates only: ')
        make(src,out,answer.strip()=='YES')
        print('Verified ZIP:',out)
    except Exception as e:
        print('Not ready. Do not share any partial output.',e)
        sys.exit(1)
