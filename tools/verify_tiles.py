#!/usr/bin/env python3
"""Validate every GLB, metre bounds, material meshes and geometry count."""
import argparse, json, pathlib, struct, math, hashlib

def verify(folder):
    m=json.loads((folder/'manifest.json').read_text())
    assert m['bounds']==[-1500,-1500,1500,1500] and m['tile_size']==250
    assert len(m['tiles'])==144 and len({(t['x'],t['z']) for t in m['tiles']})==144
    assert len(list(folder.glob('tile_*.glb')))==144
    assert len(m['roads'])>1000 and len(m['buildings'])>500
    assert len({r['name'] for r in m['roads'] if r['name']})>10
    triangles=0
    hashes={}
    for t in m['tiles']:
        assert t['origin']==[t['x']*250-1500,t['z']*250-1500]
        path=folder/t['file'];data=path.read_bytes()
        magic,version,length=struct.unpack_from('<4sII',data)
        assert (magic,version,length)==(b'glTF',2,len(data))
        jslen,typ=struct.unpack_from('<I4s',data,12)
        assert typ==b'JSON'
        doc=json.loads(data[20:20+jslen])
        offset=20+jslen
        binlen,typ=struct.unpack_from('<I4s',data,offset)
        assert typ==b'BIN\0' and offset+8+binlen==len(data)
        assert doc['nodes'][0]['name']=='Terrain'
        count=0
        for mesh in doc['meshes']:
            p=mesh['primitives'][0]
            pos=doc['accessors'][p['attributes']['POSITION']]
            normal=doc['accessors'][p['attributes']['NORMAL']]
            assert pos['count']==normal['count'] and pos['count']%3==0
            assert min(pos['min'][0],pos['min'][2])>=-.02
            assert max(pos['max'][0],pos['max'][2])<=250.02
            for a in [pos,normal]:
                view=doc['bufferViews'][a['bufferView']]
                assert view['byteOffset']+view['byteLength']<=binlen and view['byteLength']==a['count']*12
                if a is normal:
                    for x,y,z in struct.iter_unpack('<fff',data[offset+8+view['byteOffset']:offset+8+view['byteOffset']+view['byteLength']]):
                        assert math.isfinite(x+y+z) and abs(x*x+y*y+z*z-1)<.001
            count+=pos['count']//3
        assert count==t['triangles']
        triangles+=count
        hashes[t['file']]=hashlib.sha256(data).hexdigest()
    max_ring=max(sum(t['triangles'] for t in m['tiles'] if abs(t['x']-x)<=1 and abs(t['z']-z)<=1) for x in range(12) for z in range(12))
    print(f'VERIFIED: 144 GLBs | {triangles} triangles | max steady 3x3 ring {max_ring} triangles | {len(hashes)} SHA-256 hashes')
    return hashes
if __name__=='__main__':
    p=argparse.ArgumentParser();p.add_argument('folder',type=pathlib.Path);p.add_argument('--compare',type=pathlib.Path);a=p.parse_args()
    h=verify(a.folder)
    if a.compare:
        assert h==verify(a.compare)
        assert (a.folder/'manifest.json').read_bytes()==(a.compare/'manifest.json').read_bytes()
        print('DETERMINISM: identical GLB and manifest bytes')
