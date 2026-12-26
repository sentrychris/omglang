import json,glob
seen=set()
for f in sorted(glob.glob("/tmp/roms/hh/p*.json"),key=lambda s:int(s.split("/p")[-1][:-5])):
    try:d=json.load(open(f))
    except Exception as e: print(f,e);continue
    for e in d["entries"]:
        if e["slug"] in seen: continue
        seen.add(e["slug"])
        fs=[x["filename"] for x in e.get("files",[]) if x.get("playable")]
        print(e["slug"],"|",e.get("typetag"),"|",e.get("license") or e.get("gameLicense") or e.get("assetLicense"),"|",e.get("repository",""),"|",fs)
