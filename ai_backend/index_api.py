import json
from pathlib import Path
from fastapi import APIRouter, HTTPException
from pydantic import BaseModel, Field
import math
router=APIRouter()
class Area(BaseModel):
    lat:float=Field(ge=-90,le=90)
    lon:float=Field(ge=-180,le=180)
def nearby(rows,y,x):
    def dist(r):
        return math.hypot((r['lat']-y)*111,(r['lon']-x)*111*math.cos(math.radians(y)))
    return sorted((r for r in rows if dist(r)<10.2),key=dist)[:500]
@router.post('/local-repairs')
def local(pin:Area):
    path=Path(__file__).with_name('pk_repairs.json')
    if not path.is_file():
        return {'elements':[]}
    return {'elements':nearby(json.loads(path.read_text(encoding='utf8')),pin.lat,pin.lon)}
