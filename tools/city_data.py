"""Build-time map converter; only offline JSON is read by the game."""
import argparse, json, math, pathlib, urllib.request, xml.etree.ElementTree as ET
from urllib.parse import urlencode

# Compact public urban road sample, not an official navigation product.
BBOX = (7.4595, 9.0645, 7.4675, 9.0725)
WIDTHS = {"motorway": 11, "trunk": 10, "primary": 9, "secondary": 8, "tertiary": 7,
          "residential": 6, "unclassified": 6, "living_street": 5, "service": 4,
          "motorway_link": 5, "trunk_link": 5, "primary_link": 5,
          "secondary_link": 5, "tertiary_link": 5}

def synthetic():
    roads = []
    for a in (-240,-120,0,120,240):
        roads.append({"name": "", "width": 12, "points": [[a,-296],[a,296]]})
        roads.append({"name": "", "width": 12, "points": [[-296,a],[296,a]]})
    buildings = []
    for x in (-180,-60,60,180):
        for z in (-180,-60,60,180):
            for dx,dz in ((-25,-25),(-25,25),(25,-25),(25,25)):
                buildings.append({"x":x+dx,"z":z+dz,"w":22,"d":18,"h":8+((x+z+dx+dz)%17)})
    return {"name":"NaijaAxis training district","source":"synthetic","bounds":[-300,-300,300,300],
            "spawn":[0,40,0],"roads":roads,"buildings":buildings}

def clip(a,b,bounds):
    x0,z0,x1,z1=bounds
    dx=b[0]-a[0]; dz=b[1]-a[1]; lo,hi=0.,1.
    for p,q in ((-dx,a[0]-x0),(dx,x1-a[0]),(-dz,a[1]-z0),(dz,z1-a[1])):
        if abs(p)<1e-9:
            if q<0:return None
        elif p<0:lo=max(lo,q/p)
        else:hi=min(hi,q/p)
        if lo>hi:return None
    return [[round(a[0]+dx*t,2),round(a[1]+dz*t,2)] for t in (lo,hi)]

def convert(xml_path):
    root=ET.parse(xml_path).getroot()
    lon0=(BBOX[0]+BBOX[2])/2; lat0=(BBOX[1]+BBOX[3])/2
    sx=111320*math.cos(math.radians(lat0)); sz=111320
    def project(lat,lon):return [(lon-lon0)*sx,(lat0-lat)*sz]
    bounds=[-((BBOX[2]-BBOX[0])*sx/2),-((BBOX[3]-BBOX[1])*sz/2),((BBOX[2]-BBOX[0])*sx/2),((BBOX[3]-BBOX[1])*sz/2)]
    nodes={n.get("id"):project(float(n.get("lat")),float(n.get("lon"))) for n in root.findall("node")}
    roads=[]; buildings=[]; candidates=[]
    for w in root.findall("way"):
        tags={t.get("k"):t.get("v") for t in w.findall("tag")}
        refs=[n.get("ref") for n in w.findall("nd")]
        if any(n not in nodes for n in refs):continue
        pts=[nodes[n] for n in refs]
        kind=tags.get("highway")
        if kind in WIDTHS and tags.get("access") not in ("private","no") and tags.get("tunnel")!="yes":
            width=WIDTHS[kind]
            try: width=max(width,min(18,float(tags.get("lanes","0"))*3.25))
            except ValueError: pass
            for a,b in zip(pts,pts[1:]):
                pair=clip(a,b,bounds)
                if not pair or math.dist(*pair)<1:continue
                roads.append({"name":tags.get("name",""),"width":width,"points":pair})
                mid=[sum(p[i] for p in pair)/2 for i in (0,1)]
                if math.dist(*pair)>20 and abs(mid[0])<bounds[2]-55 and abs(mid[1])<bounds[3]-55:
                    candidates.append((math.dist(mid,[0,0]),mid,pair))
        if tags.get("building") and len(pts)>=4 and refs[0]==refs[-1]:
            x1,z1=map(min,zip(*pts)); x2,z2=map(max,zip(*pts)); x=(x1+x2)/2; z=(z1+z2)/2
            if x1<bounds[0] or z1<bounds[1] or x2>bounds[2] or z2>bounds[3]:continue
            if not (2<x2-x1<65 and 2<z2-z1<65):continue
            try:h=min(30,max(3,float(tags.get("height",float(tags.get("building:levels","2"))*3.2))))
            except (ValueError,TypeError):h=6.4
            buildings.append({"x":round(x,2),"z":round(z,2),"w":round(x2-x1,2),"d":round(z2-z1,2),"h":round(h,2)})
    if len(roads)<10 or not candidates:raise ValueError("Map extract has no viable road network")
    _,mid,pair=min(candidates,key=lambda item:item[0])
    # Godot faces -Z by default.
    dx=pair[1][0]-pair[0][0]; dz=pair[1][1]-pair[0][1]
    angle=math.atan2(-dx,-dz)
    return {"name":"Abuja urban sample","source":"OpenStreetMap","attribution":"© OpenStreetMap contributors · ODbL",
            "source_url":"https://www.openstreetmap.org/copyright","bounds":[round(n,2) for n in bounds],
            "spawn":[round(mid[0],2),round(mid[1],2),round(angle,5)],"roads":roads,"buildings":buildings}

def main():
    p=argparse.ArgumentParser();p.add_argument("--osm");p.add_argument("--fetch",action="store_true");p.add_argument("--output",default="maps/city.json");args=p.parse_args()
    if args.fetch:
        args.osm="maps/abuja.osm"
        url="https://api.openstreetmap.org/api/0.6/map?"+urlencode({"bbox":",".join(map(str,BBOX))})
        req=urllib.request.Request(url,headers={"User-Agent":"NaijaAxis/0.2 offline game map build (https://github.com/zillprince/NaijaAxis)"})
        with urllib.request.urlopen(req,timeout=30) as r:pathlib.Path(args.osm).write_bytes(r.read(20_000_000))
    data=convert(args.osm) if args.osm else synthetic()
    pathlib.Path(args.output).write_text(json.dumps(data,separators=(",",":"),ensure_ascii=False)+"\n")
    print(data["name"],len(data["roads"]),"road elements",len(data["buildings"]),"buildings")
if __name__=="__main__":main()
