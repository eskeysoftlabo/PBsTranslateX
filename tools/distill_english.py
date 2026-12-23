"""Build the compact second English grammar, export pairs, or replay through Lua.

Examples are synthetic. Each carries an alignment for an object inside a predicate
and an inflected predicate inside a sentence. Count one phrase per distinct source
regardless of how many conjugations, spellings or sentences it occurs in.
"""
from collections import Counter, defaultdict
import argparse
import json
import random
import re
import subprocess
import sys

sys.dont_write_bytecode = True
from eso_phrases import BASE, WORDS, FIXED, PREDICATES
from eso_frames import ENDINGS, FORMS, FRAMES, expand

TARGET = BASE / "EnglishPatterns.lua"


def key(s):
    return " ".join(s.lower().replace("’", "").replace("'", "").split())


def unique(table, en, ja):
    if table.setdefault(en, ja) != ja:
        raise ValueError(f"Conflicting readings for {en}: {table[en]} vs {ja}")


def phrases():
    # Each value carries the uninflected Japanese predicate and its dependency
    # (object type and source surface). No Japanese morphology added to counts.
    data = defaultdict(dict)
    for kind, words in WORDS.items():
        for en, ja in words.items():
            unique(data[kind], en, (ja, kind, en))
    for kind, pattern, template in PREDICATES:
        for obj, noun in WORDS[kind].items():
            en = pattern.replace("@", obj)
            jp = template.replace("@", noun)
            unique(data["act"], en, (jp, kind, obj))
    for en, jp in FIXED.items():
        unique(data["act"], en, (jp, "", ""))
    return data


def aligned(data):
    # Round-robin over shuffled predicates ensures *all* readings are observed.
    pools = {kind: sorted(words) for kind, words in data.items()}
    # "help me", "take us", "use your ult" require a second-person
    # request. Do not pair these with promises made by the speaker.
    directed = {p for p in pools["act"] if re.search(r"\b(me|us|you|your)\b", p)}
    pools["directed"] = sorted(directed)
    pools["act"] = sorted(set(pools["act"]) - directed)
    # Timing advice in a fight should concern the party, mechanics or movement.
    # Inventory and price restrictions need an item, not a person or location.
    coverage = set(pools)
    for name in ("act", "directed"):
        pools[name + "_fight"] = [s for s in pools[name]
            if data["act"][s][1] in ("player", "point", "quest", "")
            and not s.startswith(("thank ", "ask ", "explain ", "look for ", "show ", "give me a hand"))]
    pools["inventory"] = [s for s in pools["act"] if data["act"][s][1] in ("loot", "material")
                          and s.startswith(("buy ", "get ", "take ", "grab ", "find ", "trade ", "farm ", "stock up "))]
    pools["gold"] = [s for s in pools["act"] if s.startswith(("buy ", "repair ", "upgrade ", "improve "))]
    rng = random.Random(110)
    for pool in pools.values():
        rng.shuffle(pool)
    offsets = Counter()
    seen = {}
    for kind, en, ja in FRAMES:
        if en.count("@") != 1 or ja.count("@") != 1:
            raise ValueError(en)
        form = ja[ja.index("@")+1] if kind == "act" else ""
        request = re.search(r"(?:can you |could you |please |pls |would you be able to |can someone |could someone |i need you to |can anyone )@$", en)
        distribution = [(kind, 14 if kind == "act" else 12)]
        if kind == "act" and request:
            distribution.append(("directed", 15))
        for name, count in distribution:
            if kind == "act":
                if "inventory" in en:
                    name = "inventory"
                elif "out of gold" in en:
                    name = "gold"
                elif re.search("everyone is here|everyone is ready|the tank|the healer|we wipe|we're all inside|i say go|the boss|the adds|before we pull|in combat|the next boss", en):
                    name += "_fight"
            pool = pools[name]
            for _ in range(count):
                phrase = pool[offsets[name] % len(pool)]
                offsets[name] += 1
                base, obj_kind, obj = data[kind][phrase]
                translated = expand(base, form) if form else base
                source = en.replace("@", phrase)
                target = ja.replace("@"+form, translated)
                if key(source) in seen:
                    unique(seen, key(source), target)
                    continue
                seen[key(source)] = target
                yield source, target, en.index("@"), ja.index("@"), phrase, translated, kind, form, base, obj_kind, obj
    assert all(offsets[k] >= len(pool) for k, pool in pools.items() if k in coverage)


def learn(records):
    frames, support, predicates, objects, fixed, readings = {}, Counter(), {}, defaultdict(dict), {}, {}
    for en, ja, a, b, span, target, kind, form, base, group, obj in records:
        left, right = en[:a], en[a+len(span):]
        head, tail = ja[:b], ja[b+len(target):]
        if left + span + right != en or head + target + tail != ja:
            raise ValueError(f"Bad alignment in {en}")
        shape = (key(left + "@" + right), kind)
        unique(frames, shape, (head + "@" + tail, form))
        support[shape] += 1
        if kind == "act":
            unique(readings, key(span), expand(base, "P"))
            if not obj:
                unique(fixed, key(span), base)
                continue
            # Recover a reusable object rule, retaining the original alignment
            # even when its surface appears twice in the same string.
            noun = WORDS[group][obj]
            options = [(p, t) for g, p, t in PREDICATES if g == group and p.replace("@", obj) == span]
            if len(options) != 1:
                raise ValueError(span)
            p, t = options[0]
            if t.replace("@", noun) != base:
                raise ValueError(base)
            unique(predicates, (key(p), group), t)
        unique(objects[group], key(obj), WORDS[group][obj])
    if min(support.values()) < 2 or len(frames) != len(FRAMES):
        raise ValueError("A sentence template needs two distinct examples")
    shapes = {re.sub("[^a-z@ ]", "", en) for en, kind in frames}
    # Also report a conservative count ignoring numbers, punctuation and case.
    canonical = {re.sub("[^a-z ]", "", en) for en in readings}
    print(f"training={len(records)} frames={len(shapes)} predicates={len(readings)} "
          f"without_digits={len(canonical)} object_rules={len(predicates)} min_support={min(support.values())}")
    if len(canonical) < 10000 or len(shapes) < 1000 or len(records) < 10000:
        raise ValueError("Coverage fell below target")
    return objects, predicates, fixed, frames


def quote(value):
    return json.dumps(value, ensure_ascii=False)


def compile_model(learned):
    objects, predicates, fixed, frames = learned
    lines = ["-- Generated by tools/distill_english.py. No training data is read in-game.",
             "PBsTranslateX.EnglishPatterns = {"]
    for group, table in (("objects", objects), ("fixed", {"act": fixed})):
        lines.append(f"\t{group} = {{")
        for kind, values in sorted(table.items()):
            lines.append(f"\t\t{kind} = {{")
            lines.extend(f"\t\t\t[{quote(en)}] = {quote(ja)}," for en, ja in sorted(values.items()))
            lines.append("\t\t},")
        lines.append("\t},")
    lines.append("\tendings = {")
    for char, endings in ENDINGS.items():
        lines.append("\t\t" + char + " = { " + ", ".join(quote(e) for e in endings.split(" ")) + " },")
    lines.append("\t},")
    for name, rules in (("predicates", predicates), ("frames", frames)):
        # Prefix buckets, sorted most specific first to bound work on a miss.
        groups = defaultdict(list)
        for (en, kind), val in rules.items():
            left, right = en.split("@")
            text, form = val if name == "frames" else (val, "")
            groups[left].append((right, kind, text, FORMS.index(form)+1 if form else 0))
        lines.append(f"\t{name} = {{")
        for left, entries in sorted(groups.items()):
            lines.append(f"\t\t[{quote(left)}] = {{")
            for row in sorted(entries, key=lambda r: -len(r[0])):
                lines.append("\t\t\t{ " + ", ".join(map(quote, row)) + " },")
            lines.append("\t\t},")
        lines.append("\t},")
    lines.append("}")
    return "\n".join(lines) + "\n"


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true")
    parser.add_argument("--export", metavar="PATH", help="write the synthetic teacher pairs for inspection")
    args = parser.parse_args()
    data = phrases()
    records = list(aligned(data))
    content = compile_model(learn(records))
    if args.check:
        if content != TARGET.read_text(encoding="utf-8"):
            raise SystemExit("Stale EnglishPatterns.lua")
    else:
        TARGET.write_text(content, encoding="utf-8")
    if args.export:
        with open(args.export, "w", encoding="utf-8") as out:
            for en, ja, *rest in records:
                print(en, ja, sep="\t", file=out)


if __name__ == "__main__":
    main()
