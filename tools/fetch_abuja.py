#!/usr/bin/env python3
"""Optional source refresh. Default CI uses the committed offline snapshot."""
import argparse, gzip, pathlib, urllib.request, xml.etree.ElementTree as ET
from urllib.parse import urlencode

BBOX=(7.450,9.055,7.4773,9.08195)
KEYS=('highway','name','width','lanes','access','motor_vehicle','vehicle','tunnel','bridge','layer','building','height','building:levels')

def snapshot(raw):
    root=ET.fromstring(raw)
    bounds=root.find('bounds')
    if root.tag!='osm' or bounds is None:raise ValueError('Not a bounded OSM XML extract')
    out=ET.Element('osm',{'version':'0.6','generator':'NaijaAxis geometry snapshot','copyright':'OpenStreetMap contributors','license':'https://www.openstreetmap.org/copyright'})
    ET.SubElement(out,'bounds',bounds.attrib)
    used=set()
    for w in root.findall('way'):
        tags={t.get('k'):t.get('v') for t in w.findall('tag')}
        if not ('highway' in tags or 'building' in tags):continue
        o=ET.SubElement(out,'way',{'id':w.get('id')})
        for n in w.findall('nd'):
            ET.SubElement(o,'nd',{'ref':n.get('ref')});used.add(n.get('ref'))
        for k in KEYS:
            if k in tags:ET.SubElement(o,'tag',{'k':k,'v':tags[k]})
    for n in root.findall('node'):
        if n.get('id') in used:ET.SubElement(out,'node',{k:n.get(k) for k in ('id','lat','lon')})
    return ET.tostring(out,encoding='utf-8',xml_declaration=True)

def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument('--osm',type=pathlib.Path,help='Use a previously downloaded OSM XML file instead of fetching')
    p.add_argument('--output',type=pathlib.Path,default=pathlib.Path('maps/source/abuja.osm.gz'))
    a=p.parse_args()
    if a.osm:raw=a.osm.read_bytes()
    else:
        url='https://api.openstreetmap.org/api/0.6/map?'+urlencode({'bbox':','.join(map(str,BBOX))})
        req=urllib.request.Request(url,headers={'User-Agent':'NaijaAxis milestone 1 offline game (https://github.com/zillprince/NaijaAxis)'})
        with urllib.request.urlopen(req,timeout=90) as r:raw=r.read(50_000_001)
        if len(raw)>50_000_000:raise ValueError('Extract too large')
    data=snapshot(raw)
    a.output.parent.mkdir(parents=True,exist_ok=True)
    with gzip.GzipFile(a.output,'wb',mtime=0) as f:f.write(data)
    print(a.output)
if __name__=='__main__':main()
