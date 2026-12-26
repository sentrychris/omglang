import json,glob,urllib.parse
seen=set()
for f in glob.glob("/tmp/roms/hh/p*.json"):
    for e in json.load(open(f))["entries"]:
        if e["slug"] in seen or e.get("commercial"): continue
        seen.add(e["slug"])
        for x in e.get("files",[]):
            if x.get("playable"):
                print("https://hh3.gbdev.io/static/database-gba/entries/"+urllib.parse.quote(e["slug"])+"/"+urllib.parse.quote(x["filename"])+"\t"+e["slug"]+".gba"); break
