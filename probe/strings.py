import glob, os, plistlib, re
want = re.compile(r"^(Open Anyway|Don.t Allow|Move to Trash|Go to the folder:?|Go to Folder:?|Select|Open|Terminal|Privacy & Security|Paste Anyway|Don.t Paste|Downloads|System Settings)$|would like to access files in your Downloads|Apple could not verify|Not Opened|Possible malware|was blocked to protect", re.I)
roots = ["/System/Library/CoreServices", "/System/Library/Frameworks/AppKit.framework", "/System/Library/PrivateFrameworks/TCC.framework", "/System/Library/ExtensionKit/Extensions", "/System/Applications/Utilities/Terminal.app", "/System/Library/PrivateFrameworks/XprotectFramework.framework", "/System/Applications/System Settings.app"]
seen = set()
for root in roots:
    for folder, _, files in os.walk(root):
        for n in files:
            if not n.endswith(".loctable"): continue
            path = os.path.join(folder, n)
            try: data = plistlib.load(open(path, "rb"))
            except Exception: continue
            en = data.get("en") or data.get("en_US") or {}
            for k, v in en.items():
                if isinstance(v, str) and want.search(v):
                    row = (v, (data.get("uk") or {}).get(k), (data.get("ru") or {}).get(k))
                    if row in seen: continue
                    seen.add(row); print(path.replace("/System/", ""), "|", k, "|", " || ".join(str(x).replace("\n", " ") for x in row))
