"""Turns `xcresulttool export attachments` output into a browsable gallery.

Usage: python3 screenshot_gallery.py <export-dir> <out-dir> <commit>
Writes readable PNG names and a README.md that GitHub renders as a gallery.
"""
import json, os, re, shutil, sys

src, out, commit = sys.argv[1], sys.argv[2], sys.argv[3]
os.makedirs(out, exist_ok=True)
items = []
try:
    manifest = json.load(open(os.path.join(src, "manifest.json")))
    for test in manifest:
        for a in test.get("attachments", []):
            exported = a.get("exportedFileName", "")
            if not exported.lower().endswith((".png", ".jpg", ".jpeg", ".heic")):
                continue
            name = a.get("suggestedHumanReadableName") or exported
            name = re.sub(r"_\d+_[0-9A-Fa-f-]{36}", "", os.path.splitext(name)[0])
            failure = a.get("isAssociatedWithFailure", False)
            items.append((name + (" (Fehler)" if failure else ""), exported))
except Exception as error:  # fall back to all images
    print("manifest not readable:", error)
    for f in sorted(os.listdir(src)):
        if f.lower().endswith((".png", ".jpg", ".jpeg")):
            items.append((os.path.splitext(f)[0], f))

items.sort(key=lambda i: i[0])
lines = [f"# PÓTHOS – Screenshots\n", f"Automatisch erzeugt im iPhone-Simulator mit Beispieldaten (Stand `{commit}`).\n"]
for name, exported in items:
    safe = re.sub(r"[^A-Za-z0-9ÄÖÜäöüß._-]+", "-", name).strip("-") + os.path.splitext(exported)[1]
    shutil.copy(os.path.join(src, exported), os.path.join(out, safe))
    lines.append(f"## {name}\n\n<img src=\"{safe}\" width=\"320\">\n")
open(os.path.join(out, "README.md"), "w").write("\n".join(lines))
print(f"{len(items)} screenshots")
