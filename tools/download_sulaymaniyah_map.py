#!/usr/bin/env python3
"""Fetch real-scale road/building footprints for central Sulaymaniyah from OSM."""
import json, time, urllib.parse, urllib.request
from pathlib import Path

SOUTH, WEST, NORTH, EAST = 35.522, 45.385, 35.592, 45.485
QUERY = f"""
[out:json][timeout:180];
(
 way["highway"]({SOUTH},{WEST},{NORTH},{EAST});
 way["building"]({SOUTH},{WEST},{NORTH},{EAST});
 node["name"]["tourism"]({SOUTH},{WEST},{NORTH},{EAST});
 node["name"]["historic"]({SOUTH},{WEST},{NORTH},{EAST});
 node["name"]["leisure"="park"]({SOUTH},{WEST},{NORTH},{EAST});
 node["name"]["amenity"~"museum|place_of_worship"]({SOUTH},{WEST},{NORTH},{EAST});
 way["name"]["tourism"]({SOUTH},{WEST},{NORTH},{EAST});
 way["name"]["historic"]({SOUTH},{WEST},{NORTH},{EAST});
 way["name"]["leisure"="park"]({SOUTH},{WEST},{NORTH},{EAST});
 way["name"]["amenity"~"museum|place_of_worship"]({SOUTH},{WEST},{NORTH},{EAST});
);
out body;
>;
out skel qt;
"""
def main():
    body=urllib.parse.urlencode({"data":QUERY}).encode()
    data=None
    for endpoint in ("https://overpass-api.de/api/interpreter","https://overpass.kumi.systems/api/interpreter"):
        try:
            req=urllib.request.Request(endpoint,data=body,headers={"User-Agent":"SulaymaniyahTheStreets/0.3 map importer"})
            with urllib.request.urlopen(req,timeout=220) as response: data=json.loads(response.read().decode())
            break
        except Exception as error:
            print("Map endpoint unavailable:",error); time.sleep(2)
    if data is None: raise SystemExit("Could not download OSM data. Please retry later.")
    nodes={}; ways=[]; places=[]
    for item in data.get("elements",[]):
        if item["type"]=="node":
            nodes[str(item["id"])]=[item["lat"],item["lon"]]
            tags=item.get("tags",{})
            if tags.get("name") and any(k in tags for k in ("tourism","historic","leisure","amenity")):
                places.append({"name":tags["name"],"lat":item["lat"],"lon":item["lon"]})
        elif item["type"]=="way":
            tags=item.get("tags",{})
            ids=item.get("nodes",[])
            if "highway" in tags: kind="road"
            elif "building" in tags: kind="building"
            elif tags.get("name") and any(k in tags for k in ("tourism","historic","leisure","amenity")):
                coords=[nodes.get(str(n)) for n in ids]
                coords=[c for c in coords if c]
                if coords:
                    places.append({"name":tags["name"],"lat":sum(c[0] for c in coords)/len(coords),"lon":sum(c[1] for c in coords)/len(coords)})
                continue
            else: continue
            height=8.0
            try: height=max(3.0,min(80.0,float(tags.get("height","").replace("m","").strip())))
            except Exception:
                try: height=max(3.0,min(80.0,float(tags.get("building:levels",2))*3.2))
                except Exception: pass
            ways.append({"kind":kind,"highway":tags.get("highway",""),"height":height,"nodes":ids})
    out=Path("data"); out.mkdir(exist_ok=True)
    target=out/"sulaymaniyah_osm.json"
    target.write_text(json.dumps({"source":"OpenStreetMap","nodes":nodes,"ways":ways,"places":places},separators=(",",":")),encoding="utf-8")
    print(f"Saved {len(ways)} mapped roads/buildings and {len(places)} named places to {target}")
    print("© OpenStreetMap contributors — https://www.openstreetmap.org/copyright")
if __name__=="__main__": main()
