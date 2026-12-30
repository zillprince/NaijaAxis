#!/usr/bin/env python3
"""Deterministic, dependency-free OSM XML (.osm or .osm.gz) -> glTF 2.0 tiles.
Coordinates: local metres, X east, Y up, Z south.  Flat terrain, no DEM.
"""
import argparse, gzip, hashlib, json, math, pathlib, struct, xml.etree.ElementTree as ET
from collections import defaultdict, Counter
from city_data import WIDTHS, clip

TILE=250
SIZE=3000
HALF=SIZE/2
CENTER=(9.068475,7.46365)   # lat, lon; central Abuja / Wuse
BOUNDS=(-HALF,-HALF,HALF,HALF)
N=SIZE//TILE
MATERIALS=[("Terrain",[.24,.31,.15,1]),("Roads",[.075,.087,.095,1]),
           ("Buildings",[.53,.45,.33,1]),("Markings",[.76,.74,.60,1])]
EPS=1e-7

def cross(a,b,c):
    return (b[0]-a[0])*(c[1]-a[1])-(b[1]-a[1])*(c[0]-a[0])

def clean(poly):
    p=[]
    for a in poly:
        if not p or math.dist(a,p[-1])>EPS:p.append(a)
    if len(p)>1 and math.dist(p[0],p[-1])<EPS:p.pop()
    changed=True
    while changed and len(p)>3:
        changed=False
        for i in range(len(p)):
            if abs(cross(p[i-1],p[i],p[(i+1)%len(p)]))<EPS:
                p.pop(i);changed=True;break
    if len(p)>=3 and sum(a[0]*b[1]-a[1]*b[0] for a,b in zip(p,p[1:]+p[:1]))<0:p.reverse()
    return p

def triangulate(poly):
    """Ear clipping for simple concave footprints. Invalid polygons are rejected."""
    p=clean(poly)
    if len(p)<3:return []
    ids=list(range(len(p)));result=[]
    while len(ids)>3:
        for j,i in enumerate(ids):
            a,b,c=p[ids[j-1]],p[i],p[ids[(j+1)%len(ids)]]
            if cross(a,b,c)<=EPS:continue
            if any(cross(a,b,p[k])>=-EPS and cross(b,c,p[k])>=-EPS and cross(c,a,p[k])>=-EPS
                   for k in ids if k not in (ids[j-1],i,ids[(j+1)%len(ids)])):continue
            result.append([a,b,c]);ids.pop(j);break
        else:return []
    a,b,c=[p[i] for i in ids]
    if cross(a,b,c)<=EPS:return []
    return result+[[a,b,c]]

def clip_poly(poly,box):
    for axis,limit,sign in [(0,box[0],1),(0,box[2],-1),(1,box[1],1),(1,box[3],-1)]:
        out=[]
        if not poly:return []
        prev=poly[-1];pin=sign*(prev[axis]-limit)>=-EPS
        for point in poly:
            inside=sign*(point[axis]-limit)>=-EPS
            if inside!=pin:
                t=(limit-prev[axis])/(point[axis]-prev[axis])
                out.append(tuple(prev[i]+t*(point[i]-prev[i]) for i in range(2)))
            if inside:out.append(point)
            prev,pin=point,inside
        poly=out
    return clean(poly)

def cells(poly):
    x0,z0=map(min,zip(*poly));x1,z1=map(max,zip(*poly))
    if x1<-HALF or x0>HALF or z1<-HALF or z0>HALF:return
    for x in range(max(0,int(math.floor((x0+HALF)/TILE))),min(N-1,int(math.floor((x1+HALF)/TILE)))+1):
        for z in range(max(0,int(math.floor((z0+HALF)/TILE))),min(N-1,int(math.floor((z1+HALF)/TILE)))+1):
            yield x,z

def box_for(key):
    x,z=key; a=x*TILE-HALF;b=z*TILE-HALF
    return a,b,a+TILE,b+TILE

def rectangle(a,b,width):
    dx,dz=b[0]-a[0],b[1]-a[1];length=math.hypot(dx,dz)
    if length<EPS:return []
    dx,dz=dx/length,dz/length
    sx,sz=-dz*width/2,dx*width/2
    # extend at both ends to cover bends/joins, then clip to tile footprint
    end=min(width*.35,length*.4)
    a=(a[0]-dx*end,a[1]-dz*end);b=(b[0]+dx*end,b[1]+dz*end)
    return clean([(a[0]+sx,a[1]+sz),(a[0]-sx,a[1]-sz),(b[0]-sx,b[1]-sz),(b[0]+sx,b[1]+sz)])

class Tile:
    def __init__(self,key):
        self.key=key;self.box=box_for(key);self.vertices=[[] for _ in MATERIALS];self.normals=[[] for _ in MATERIALS]
        a,b,c,d=self.box
        self.horizontal(0,[(a,b),(c,b),(c,d),(a,d)],.025)
    def tri(self, material, points):
        a,b,c=points
        u=[b[i]-a[i] for i in range(3)];v=[c[i]-a[i] for i in range(3)]
        n=(u[1]*v[2]-u[2]*v[1],u[2]*v[0]-u[0]*v[2],u[0]*v[1]-u[1]*v[0])
        l=math.sqrt(sum(x*x for x in n))
        if l<EPS:return
        self.vertices[material].extend((x-self.box[0],y,z-self.box[1]) for x,y,z in points)
        self.normals[material].extend([tuple(x/l for x in n)]*3)
    def horizontal(self,material,poly,h):
        if len(poly)<3:return
        for i in range(1,len(poly)-1):
            self.tri(material,[(x,h,z) for x,z in (poly[0],poly[i+1],poly[i])])
    def wall(self,a,b,h):
        self.tri(2,[(a[0],.025,a[1]),(b[0],h,b[1]),(b[0],.025,b[1])])
        self.tri(2,[(a[0],.025,a[1]),(a[0],h,a[1]),(b[0],h,b[1])])
    def write(self,path):
        data=bytearray();views=[];accessors=[];meshes=[];nodes=[]
        def accessor(arr,position):
            offset=len(data)
            data.extend(struct.pack('<'+'f'*len(arr)*3,*(x for row in arr for x in row)))
            views.append({"buffer":0,"byteOffset":offset,"byteLength":len(data)-offset,"target":34962})
            a={"bufferView":len(views)-1,"componentType":5126,"count":len(arr),"type":"VEC3"}
            if position:a.update(min=[min(x) for x in zip(*arr)],max=[max(x) for x in zip(*arr)])
            accessors.append(a);return len(accessors)-1
        for i,(label,_) in enumerate(MATERIALS):
            if not self.vertices[i]:continue
            p=accessor(self.vertices[i],True);n=accessor(self.normals[i],False)
            meshes.append({"name":label,"primitives":[{"attributes":{"POSITION":p,"NORMAL":n},"material":i,"mode":4}]})
            nodes.append({"name":label,"mesh":len(meshes)-1})
        doc={"asset":{"version":"2.0","generator":"NaijaAxis OSM tile pipeline"},"scene":0,
             "scenes":[{"nodes":list(range(len(nodes)))}],"nodes":nodes,"meshes":meshes,
             "buffers":[{"byteLength":len(data)}],"bufferViews":views,"accessors":accessors,
             "materials":[{"name":label,"pbrMetallicRoughness":{"baseColorFactor":c,"metallicFactor":0,"roughnessFactor":.9},"doubleSided":i==2} for i,(label,c) in enumerate(MATERIALS)]}
        js=json.dumps(doc,separators=(',',':')).encode();js+=b' '*((-len(js))%4)
        data+=b'\0'*((-len(data))%4)
        path.write_bytes(struct.pack('<4sII',b'glTF',2,12+8+len(js)+8+len(data))+struct.pack('<I4s',len(js),b'JSON')+js+struct.pack('<I4s',len(data),b'BIN\0')+data)
        return sum(len(v)//3 for v in self.vertices)

def number(tags,key,default):
    try:return float(tags.get(key,str(default)).split(' ')[0])
    except (ValueError,TypeError):return default

def convert(input_path,output,center=CENTER):
    raw=gzip.open(input_path,'rb').read() if str(input_path).endswith('.gz') else input_path.read_bytes()
    root=ET.fromstring(raw)
    lat0,lon0=center;scale_x=111320*math.cos(math.radians(lat0));scale_z=111320
    def project(n):return (round((float(n.get('lon'))-lon0)*scale_x,3),round((lat0-float(n.get('lat')))*scale_z,3))
    coverage=root.find('bounds')
    if coverage is not None:
        west=(float(coverage.get('minlon'))-lon0)*scale_x
        east=(float(coverage.get('maxlon'))-lon0)*scale_x
        north=(lat0-float(coverage.get('maxlat')))*scale_z
        south=(lat0-float(coverage.get('minlat')))*scale_z
        if west>-HALF+1 or east<HALF-1 or north>-HALF+1 or south<HALF-1:
            raise ValueError("OSM bounds do not cover the requested 3 km square")
    nodes={n.get('id'):project(n) for n in root.findall('node')}
    tiles={(x,z):Tile((x,z)) for x in range(N) for z in range(N)}
    roads=[];buildings=[];candidates=[];stats=Counter()
    def surface(poly,material,h):
        if not poly:return
        for key in cells(poly):
            clipped=clip_poly(poly,tiles[key].box)
            tiles[key].horizontal(material,clipped,h)
    for way in root.findall('way'):
        tags={t.get('k'):t.get('v') for t in way.findall('tag')}
        refs=[n.get('ref') for n in way.findall('nd')]
        if any(n not in nodes for n in refs):stats['incomplete_ways']+=1;continue
        pts=[nodes[n] for n in refs]
        kind=tags.get('highway')
        if kind in WIDTHS and not any(tags.get(k) in ('private','no') for k in ('access','vehicle','motor_vehicle')) and tags.get('tunnel','no')=='no':
            width=max(3,min(24,number(tags,'width',max(WIDTHS[kind],number(tags,'lanes',0)*3.25))))
            for a,b in zip(pts,pts[1:]):
                pair=clip(a,b,BOUNDS)
                if not pair or math.dist(*pair)<.25:continue
                a,b=map(tuple,pair);length=math.dist(a,b)
                roads.append({"id":way.get('id'),"name":tags.get('name',''),"width":round(width,2),"points":[a,b]})
                surface(rectangle(a,b,width),1,.06)
                if width>=7 and length>13:
                    dx,dz=(b[0]-a[0])/length,(b[1]-a[1])/length
                    for t in range(5,int(length)-4,12):
                        surface(rectangle((a[0]+dx*t,a[1]+dz*t),(a[0]+dx*(t+2.5),a[1]+dz*(t+2.5)),.12),3,.067)
                mid=((a[0]+b[0])/2,(a[1]+b[1])/2)
                if length>30 and width>=6 and max(map(abs,mid))<HALF-100:
                    candidates.append((math.hypot(*mid)+(0 if kind in ('primary','secondary','tertiary','residential') else 200),mid,a,b))
        if tags.get('building') and tags['building']!='no' and len(pts)>=4 and refs[0]==refs[-1]:
            poly=clean(pts)
            keys=list(cells(poly)) if poly else []
            if not keys:continue
            tris=triangulate(poly)
            if not tris:stats['invalid_footprints']+=1;continue
            h=max(3,min(120,number(tags,'height',number(tags,'building:levels',2)*3.2)))
            if not any(clip_poly(t,BOUNDS) for t in tris):continue
            buildings.append({"id":way.get('id'),"height":round(h,2),"footprint":poly})
            for t in tris:surface(t,2,h)
            for a,b in zip(poly,poly[1:]+poly[:1]):
                for key in cells([a,b]):
                    segment=clip(a,b,tiles[key].box)
                    if segment and math.dist(*segment)>.01:tiles[key].wall(*segment,h)
    if not roads or not buildings or not candidates:raise ValueError('No viable roads/buildings/spawn in requested area')
    # Avoid spawning inside a building AABB. This is conservative, not a survey.
    bboxes=[(*map(min,zip(*b['footprint'])),*map(max,zip(*b['footprint']))) for b in buildings]
    for _,mid,a,b in sorted(candidates):
        if not any(x-4<mid[0]<X+4 and z-4<mid[1]<Z+4 for x,z,X,Z in bboxes):break
    else:raise ValueError('No safe spawn found')
    yaw=math.atan2(-(b[0]-a[0]),-(b[1]-a[1]))
    output.mkdir(parents=True,exist_ok=True)
    records=[]
    for key,tile in sorted(tiles.items()):
        name=f'tile_{key[0]:02d}_{key[1]:02d}.glb'
        count=tile.write(output/name)
        records.append({"x":key[0],"z":key[1],"origin":[tile.box[0],tile.box[1]],"file":name,"triangles":count})
    manifest={"version":1,"name":"Central Abuja — Milestone 1","source":"OpenStreetMap","attribution":"© OpenStreetMap contributors · ODbL","source_url":"https://www.openstreetmap.org/copyright","input_sha256":hashlib.sha256(raw).hexdigest(),"center_lat_lon":list(center),"bounds":list(BOUNDS),"tile_size":TILE,"terrain":"flat, no elevation data","spawn":[*mid,yaw],"roads":roads,"buildings":buildings,"tiles":records,"stats":dict(stats)}
    (output/'manifest.json').write_text(json.dumps(manifest,ensure_ascii=False,separators=(',',':'))+'\n')
    print(f'{len(records)} GLB tiles | {len(roads)} road segments | {len(buildings)} building footprints | {sum(r["triangles"] for r in records)} triangles | {stats}')
    return manifest

def main():
    p=argparse.ArgumentParser(description=__doc__);p.add_argument('--osm',type=pathlib.Path,required=True);p.add_argument('--output',type=pathlib.Path,default=pathlib.Path('maps/tiles'));p.add_argument('--lat',type=float,default=CENTER[0]);p.add_argument('--lon',type=float,default=CENTER[1]);a=p.parse_args()
    convert(a.osm,a.output,(a.lat,a.lon))
if __name__=='__main__':main()
