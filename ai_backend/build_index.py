"""Optional one-time local index of Pakistan OSM repair nodes and ways."""
from pathlib import Path
import osmium, json, tempfile, urllib.request, shutil
here = Path(__file__).resolve().parent
def repair(t):
    return t.get('shop') in ('car_repair','motorcycle_repair') or t.get('service:motorcycle:repair')=='yes'
def fields(t):
    return {k:v for k,v in t if k.startswith(('name','addr:')) or k in ('shop','phone','contact:phone','service:motorcycle:repair','opening_hours')}
def build(path):
    locations={}
    ways=[]
    needed=set()
    rows=[]
    for w in osmium.FileProcessor(str(path),osmium.osm.WAY):
        if repair(w.tags):
            ids=[n.ref for n in w.nodes]
            needed.update(ids)
            ways.append((w.id,ids,fields(w.tags)))
    for n in osmium.FileProcessor(str(path),osmium.osm.NODE):
        if n.id in needed:
            locations[n.id]=(n.location.lat,n.location.lon)
        if repair(n.tags):
            rows.append(dict(id=n.id,type='node',lat=n.location.lat,lon=n.location.lon,tags=fields(n.tags)))
    for ident,ids,tags in ways:
        coords=[locations[i] for i in ids if i in locations]
        if coords:
            lat,lon=[sum(a)/len(a) for a in zip(*coords)]
            rows.append(dict(id=ident,type='way',lat=lat,lon=lon,tags=tags))
    if not rows:
        raise RuntimeError('No mapped repairs found. Existing index unchanged.')
    out=here/'pk_repairs.json'
    tmp=out.with_suffix('.tmp')
    tmp.write_text(json.dumps(rows),encoding='utf8')
    tmp.replace(out)
    print('Pakistan repair records:',len(rows))
if __name__=='__main__':
    with tempfile.TemporaryDirectory() as td:
        f=Path(td)/'pakistan.osm.pbf'
        print('Downloading Pakistan from Geofabrik. Please wait...')
        with urllib.request.urlopen('https://download.geofabrik.de/asia/pakistan-latest.osm.pbf',timeout=100) as resp, f.open('wb') as target:
            shutil.copyfileobj(resp,target)
        print('Indexing OpenStreetMap workshops...')
        build(f)
