#!/usr/bin/env python3
"""Validasi Pomopet/Resources/chatter.json (dipakai CI).

- JSON valid dan semua bagian ada
- Setiap kalimat ≤ 100 karakter (setelah placeholder diisi contoh)
- Placeholder yang dikenal saja: {name} {time} {minutes} {task} {days} {left} {streak} {session}
- id pertanyaan unik, setiap pertanyaan punya 2–3 pilihan, followup merujuk id/pilihan yang ada
"""
import json
import os
import re
import sys

MAX = 100
KNOWN = {"name", "time", "minutes", "task", "days", "left", "streak", "session"}
SAMPLE = {"name": "Pomo", "time": "23:45", "minutes": "125", "task": "Deploy fitur X", "days": "4", "left": "15",
          "streak": "12", "session": "120"}

root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
path = os.path.join(root, "Pomopet", "Resources", "chatter.json")
errors = []


def check_line(where, text):
    for ph in re.findall(r"\{(\w+)\}", text):
        if ph not in KNOWN:
            errors.append(f"{where}: placeholder tidak dikenal {{{ph}}}")
    filled = re.sub(r"\{(\w+)\}", lambda m: SAMPLE.get(m.group(1), m.group(0)), text)
    if len(filled) > MAX:
        errors.append(f"{where}: {len(filled)} karakter (> {MAX}): {text}")
    if not text.strip():
        errors.append(f"{where}: kosong")


try:
    data = json.load(open(path, encoding="utf-8"))
except Exception as e:  # noqa: BLE001
    print(f"chatter.json tidak valid: {e}")
    sys.exit(1)

for key in ["greetings", "facts", "jokes", "walk", "breakStart"]:
    lines = data.get(key)
    if not isinstance(lines, list) or not lines:
        errors.append(f"{key}: harus list tidak kosong")
        continue
    for i, line in enumerate(lines):
        check_line(f"{key}[{i}]", line)

riddles = data.get("riddles")
if not isinstance(riddles, list) or not riddles:
    errors.append("riddles: harus list tidak kosong")
else:
    for i, r in enumerate(riddles):
        # Teks tampil dengan awalan "Tebak-tebakan: " (15 karakter).
        check_line(f"riddles[{i}].text", "Tebak-tebakan: " + r.get("text", ""))
        check_line(f"riddles[{i}].answer", r.get("answer", ""))

ids = {}
for i, q in enumerate(data.get("questions", [])):
    qid = q.get("id", "")
    if qid in ids:
        errors.append(f"questions[{i}]: id ganda '{qid}'")
    check_line(f"questions[{i}].text", q.get("text", ""))
    choices = q.get("choices", [])
    if not 2 <= len(choices) <= 3:
        errors.append(f"questions[{i}] ({qid}): harus 2–3 pilihan")
    ids[qid] = {c.get("id") for c in choices}
    for j, c in enumerate(choices):
        check_line(f"questions[{i}].choices[{j}].reply", c.get("reply", ""))
        if len(c.get("label", "")) > 18:
            errors.append(f"questions[{i}].choices[{j}].label terlalu panjang")

for i, f in enumerate(data.get("followups", [])):
    check_line(f"followups[{i}]", f.get("text", ""))
    for qid, cid in f.get("requires", {}).items():
        if qid not in ids or cid not in ids[qid]:
            errors.append(f"followups[{i}]: requires {qid}={cid} tidak ada")

for key, lines in data.get("context", {}).items():
    for i, line in enumerate(lines):
        check_line(f"context.{key}[{i}]", line)

if errors:
    print("\n".join(errors))
    sys.exit(1)

total = sum(len(data[k]) for k in ["greetings", "facts", "jokes", "walk", "breakStart"])
total += len(data["riddles"]) + len(data["questions"]) + len(data["followups"]) + sum(len(v) for v in data["context"].values())
print(f"chatter.json OK: {total} kalimat/pertanyaan.")
