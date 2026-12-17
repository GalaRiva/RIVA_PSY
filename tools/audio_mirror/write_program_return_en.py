#!/usr/bin/env python3
"""Adds the English versions of the twenty «После расставания» audios to Firestore.

Run ONLY after the files are in R2 (bucket riva-psy-audio, folder
audio/en/program_return/). Without --apply it only checks that each file is
there with the right size. With --apply it PATCHes just name_en, fileName_en and
duration_ms_en of Audio/program_return__* (the Russian fields stay as they are)
and saves a backup of the documents first.

  python3 write_program_return_en.py            # check only
  python3 write_program_return_en.py --apply    # check, then write
"""
import json, os, sys, urllib.parse
import importlib.util

HERE = os.path.dirname(os.path.abspath(__file__))
spec = importlib.util.spec_from_file_location("w", os.path.join(HERE, "write_program_depression.py"))
w = importlib.util.module_from_spec(spec)
spec.loader.exec_module(w)
MANIFEST = os.path.join(HERE, "program_return_en_manifest.json")


def main():
    apply = "--apply" in sys.argv
    man = json.load(open(MANIFEST, encoding="utf-8"))
    ok = True
    for m in man:
        size = w.r2_size(m["fileName_en"])
        state = "OK" if size == m["size"] else ("MISSING" if size is None else f"SIZE {size} != {m['size']}")
        print(f"{m['docId']:40s} {state}")
        ok = ok and state == "OK"
    if not ok:
        print("\nNot all files are in R2 with the right size. Nothing written.")
        return 1
    if not apply:
        print("\nAll files are in R2. Run again with --apply to write Firestore.")
        return 0
    tok = w.token()
    backup = {}
    for m in man:
        backup[m["docId"]] = w.fs("GET", "Audio/" + m["docId"], tok=tok)
        if backup[m["docId"]] is None:
            print("MISSING Firestore doc:", m["docId"])
            return 1
    for m in man:
        fields = {
            "name_en": {"stringValue": m["name_en"]},
            "fileName_en": {"stringValue": m["fileName_en"]},
            "duration_ms_en": {"integerValue": str(m["duration_ms_en"])},
        }
        mask = "&".join("updateMask.fieldPaths=" + k for k in fields)
        w.fs("PATCH", "Audio/" + m["docId"] + "?" + mask, {"fields": fields}, tok=tok)
        print("written", m["docId"])
    json.dump(backup, open(os.path.join(HERE, "program_return_en_audio_backup.json"), "w"), ensure_ascii=False, indent=1)
    return 0


if __name__ == "__main__":
    sys.exit(main())
