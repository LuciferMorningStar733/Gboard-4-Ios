import hashlib, json, os, random

SEED = 20270102
rng = random.Random(SEED)

LEX_PATH = os.path.join(os.path.dirname(__file__), "..", "..", "..", "Shared", "lexicon_en_in.tsv")
OUT_DIR = os.path.dirname(__file__)
os.makedirs(OUT_DIR, exist_ok=True)

# Exclude words from dev_bench / signature.cpp / glide.cpp to keep holdout strictly unseen
DEV_EXCLUDE = {
    "balloon","letter","better","little","coffee","connection","are","address","flowers",
    "international","wyd","major","finally","wapas","offenders","problem","type","keeps",
    "also","the","swipe","works","sometimes","but","when","fast","like","this","it","on",
    "messing","up","and","increasing","that","breakthrough","repeat","whole","sentence",
    "most","common","my","screen","apps","vaise","chalta","waise","theatre","buttermilk",
    "openapi","openai","optimised","initialised","manoeuvre","optimized"
}

QWERTY_ADJ = {
    'q':'wa','w':'qesa','e':'wrsd','r':'etdf','t':'ryfg','y':'tugh','u':'yijh','i':'uojk','o':'ipkl','p':'ol',
    'a':'qwsz','s':'qwedxz','d':'wersfxc','f':'ertdgcv','g':'rtyfhvb','h':'tyugjbn','j':'yuihknm','k':'uiojlm','l':'iopk',
    'z':'asx','x':'zsdc','c':'xdfv','v':'cfgb','b':'vghn','n':'bhjm','m':'njk'
}

words_all = []
tap_words = []
doubled_words = []
with open(LEX_PATH, "r", encoding="utf-8") as f:
    for line in f:
        if line.startswith("#") or not line.strip():
            continue
        parts = line.rstrip("\n").split("\t")
        if len(parts) < 3:
            continue
        w, freq, proper = parts[0], float(parts[1]), int(parts[2])
        low = w.lower()
        if low in DEV_EXCLUDE or not low.isalpha() or len(low) < 3 or len(low) > 14 or proper != 0:
            continue
        if freq >= 3500:
            words_all.append((low, freq))
            if any(low[i] == low[i+1] for i in range(len(low)-1)):
                doubled_words.append((low, freq))
        if freq >= 300 and len(low) >= 4:
            tap_words.append((low, freq))

rng.shuffle(doubled_words)
rng.shuffle(words_all)

# 1. 500 unique held-out swipe words (>= 150 doubled-letter words + 350 general words)
picked = []
seen = set()
for w, _ in doubled_words:
    if w not in seen and len(picked) < 150:
        seen.add(w)
        picked.append(w)
for w, _ in words_all:
    if w not in seen and len(picked) < 500:
        seen.add(w)
        picked.append(w)

swipe_path = os.path.join(OUT_DIR, "holdout_swipe_500.tsv")
with open(swipe_path, "w", encoding="utf-8", newline="\n") as f:
    for w in picked:
        f.write(f"{w}\n")

# 2. 1000 tap error cases (adjacent sub, omission, insertion, transposition)
tap_cases = []
tap_pool = [w for w, fr in tap_words if w not in seen]
rng.shuffle(tap_pool)
for w in tap_pool[:1000]:
    kind = rng.choice(["adj", "omit", "ins", "trans"])
    idx = rng.randint(1, len(w) - 2)
    if kind == "adj" and w[idx] in QWERTY_ADJ:
        typo = w[:idx] + rng.choice(QWERTY_ADJ[w[idx]]) + w[idx+1:]
    elif kind == "omit":
        typo = w[:idx] + w[idx+1:]
    elif kind == "ins" and w[idx] in QWERTY_ADJ:
        typo = w[:idx] + rng.choice(QWERTY_ADJ[w[idx]]) + w[idx:]
    else:
        if w[idx] != w[idx+1]:
            typo = w[:idx] + w[idx+1] + w[idx] + w[idx+2:]
        else:
            typo = w[:idx] + w[idx+1:]
    if typo != w:
        tap_cases.append((typo, w, kind))

tap_path = os.path.join(OUT_DIR, "holdout_tap_1000.tsv")
with open(tap_path, "w", encoding="utf-8", newline="\n") as f:
    for typo, target, kind in tap_cases:
        f.write(f"{typo}\t{target}\t{kind}\n")

# 3. 100 multi-word free-running prompts (3-6 words)
sent_words = [w for w, fr in words_all if fr >= 25000 and len(w) >= 2]
prompts_path = os.path.join(OUT_DIR, "holdout_prompts_100.tsv")
with open(prompts_path, "w", encoding="utf-8", newline="\n") as f:
    for _ in range(100):
        ln = rng.randint(3, 6)
        f.write(" ".join(rng.choice(sent_words) for _ in range(ln)) + "\n")

# 4. 1000 protected/clean controls
prot = []
base_clean = [
    "x_y","v1.2","foo123","abcDEF","systemd","systemctl","journalctl","rustc","xcodegen","swiftui",
    "Ameerpet","Sanathnagar","Balanagar","Hyderabad","Secunderabad","haan","nahi","yaar","bhai","bava",
    "macha","chalo","jaldi","biryani","jugaad","kaiku","nakko","kirrak","colour","organise","favourite",
    "centre","rupees","prepone","tiffin","lmao","lmfao","bruh","ngl","tbh","iykyk","delulu","rizz",
    "sidestore","altstore","trollstore","482910","https://sidestore.io","user@example.in"
]
for b in base_clean:
    prot.append(b)
for i in range(1000 - len(base_clean)):
    r = i % 5
    if r == 0:
        prot.append(f"var_{i}_id")
    elif r == 1:
        prot.append(f"v{i%9}.{i%20}.{i%7}")
    elif r == 2:
        prot.append(f"{100000 + i}")
    elif r == 3:
        prot.append(f"https://host{i}.example.in/p{i%50}")
    else:
        prot.append(f"camelCase{i}Val")

prot_path = os.path.join(OUT_DIR, "holdout_protected_1000.tsv")
with open(prot_path, "w", encoding="utf-8", newline="\n") as f:
    for p in prot:
        f.write(f"{p}\n")

manifest = {"seed": SEED, "counts": {"swipe_unique": len(picked), "tap": len(tap_cases), "prompts": 100, "protected": len(prot)}, "sha256": {}}
for p in [swipe_path, tap_path, prompts_path, prot_path]:
    manifest["sha256"][os.path.basename(p)] = hashlib.sha256(open(p, "rb").read()).hexdigest()

man_path = os.path.join(OUT_DIR, "holdout_manifest.json")
with open(man_path, "w", encoding="utf-8") as f:
    json.dump(manifest, f, indent=2)
print(json.dumps(manifest, indent=2))
