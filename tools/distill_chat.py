"""Compile bilingual examples to a small English-to-Japanese phrase grammar for ESO.

Each pair marks corresponding spans [type:surface] in English and Japanese.
Only shared structures demonstrated by multiple distinct examples are emitted.
Field types separate context-specific meanings in the learned lexicon.
A "# @clause name" section marks complete clauses that the chat reader can
combine. A new comment heading ends the section. Labels apply to templates,
so later training examples with different values inherit the same label.
"""
from collections import defaultdict
import argparse
import json
from pathlib import Path
import re

BASE = Path(__file__).resolve().parents[1]
SOURCE = BASE / "test/data/chat_teacher.tsv"
CYRO = BASE / "test/data/cyro_teacher.tsv"
TARGET = BASE / "ChatPatterns.lua"
FIELD = re.compile(r"\[([a-z]+):([^\[\]\t]+)\]")
DYNAMIC = {
    "pct": r"[0-9]{1,3}(?:\.[0-9]{1,2})?",
    "num": r"[0-9]{1,5}",
    "price": r"[0-9]{1,5}(?:\.[0-9]{1,2})?",
    "who": r"@[A-Za-z0-9_.-]+",
}


def gold_text(raw):
    """Verify aligned amounts independently of the Lua string-based converter."""
    match = re.fullmatch(r"([0-9]+|[0-9]{1,3}(?:,[0-9]{3})+)(?:\.([0-9]+))?(k|m|g| gold)", raw.lower())
    if match:
        digits, frac, unit = match.groups()
        places = {"k": 3, "m": 6}.get(unit, 0)
        frac = frac or ""
        if len(frac) <= places and len(raw) - len(unit) <= 16:
            amount = int(digits.replace(",", "") + frac.ljust(places, "0"))
            if amount > 0:
                return f"{amount:,}ゴールド"
    raise ValueError(f"Invalid gold amount: {raw}")


def parse(line):
    """Return alternating literals and typed fields, plus the aligned surfaces."""
    parts, fields = [], {}
    pos = 0
    for match in FIELD.finditer(line):
        key, value = match.groups()
        if key in fields:
            raise ValueError(f"Repeated field {key} in {line}")
        fields[key] = value
        parts.extend([line[pos:match.start()], key])
        pos = match.end()
    parts.append(line[pos:])
    if not fields or any(ch in "".join(parts) for ch in "[]#|"):
        raise ValueError(f"Missing or malformed annotation in {line}")
    return parts, fields


def normalize(text):
    return text.lower().replace("'", "").replace("’", "")


# Keep the teacher checks independent of the Lua duration reader.
SMALL = "one two three four five six seven eight nine ten eleven twelve thirteen fourteen fifteen sixteen seventeen eighteen nineteen".split()
NUMBER_WORDS = {word: i for i, word in enumerate(SMALL, 1)}
NUMBER_WORDS.update({word: i * 10 for i, word in enumerate("twenty thirty forty fifty sixty seventy eighty ninety".split(), 2)})


def departure_text(raw):
    if raw in ("an hour", "half an hour"):
        return "1時間" if raw == "an hour" else "30分"
    words = re.fullmatch(r"([a-z]+)(?:[ -]([a-z]+))?(?: ([a-z]+))?", raw)
    if words and words[1] in NUMBER_WORDS:
        amount, unit = NUMBER_WORDS[words[1]], words[2]
        if amount >= 20 and NUMBER_WORDS.get(words[2], 10) < 10:
            amount += NUMBER_WORDS[words[2]]
            unit = words[3]
        elif words[3] or "-" in raw:
            raise ValueError(f"Invalid departure time: {raw}")
        raw = str(amount) + (unit or "")
    hours = re.fullmatch(r"([0-9]{1,2}) *(?:h|hrs?|hours?) *([0-5]?[0-9]) *(?:m|mins?|minutes?)", raw)
    if hours:
        return f"{hours[1]}時間{hours[2]}分"
    single = re.fullmatch(r"([1-9][0-9]{0,2}) *(s|secs?|seconds?|m|mins?|minutes?|h|hrs?|hours?)?", raw)
    if not single or (not single[2] and int(single[1]) > 180):
        raise ValueError(f"Invalid departure time: {raw}")
    unit = {"s": "秒", "m": "分", "h": "時間"}[(single[2] or "m")[0]]
    return single[1] + unit


def template_for(source):
    return tuple(normalize(p) if i % 2 == 0 else p for i, p in enumerate(source))


def train(records):
    lexicon = defaultdict(dict)
    support = defaultdict(set)
    frames = {}
    for lineno, (source, values), (target, translations) in records:
        if values.keys() != translations.keys():
            raise ValueError(f"{lineno}: Unaligned fields")
        template = template_for(source)
        positions = {key: f"#{index}" for index, key in enumerate(values, 1)}
        output = "".join(positions[p] if i % 2 else p for i, p in enumerate(target))
        if frames.setdefault(template, output) != output:
            raise ValueError(f"{lineno}: Ambiguous word order for {template}")
        if len(values) == 1 and not template[0] and not template[2]:
            raise ValueError(f"{lineno}: Whole-sentence lookup is not a frame")
        for key, value in values.items():
            translated = translations[key]
            if key in ("gold", "counter"):
                if translated != gold_text(value):
                    raise ValueError(f"{lineno}: Price changed in translation: {value} -> {translated}")
            elif key == "deadlinein":
                if template[-3:] != (" ", "deadlinein", "") or template[-4] != "timedexit":
                    raise ValueError(f"{lineno}: Duration must follow a departure at the end of the clause")
                if translated != departure_text(value):
                    raise ValueError(f"{lineno}: Departure time changed in translation")
            elif key in ("rank", "nowrank"):
                match = re.fullmatch(r"([1-9][0-9]{0,3})(st|nd|rd|th)", value)
                if not match or match[1] != translated:
                    raise ValueError(f"{lineno}: Modified queue position in translation")
                n = int(translated)
                suffix = "th" if 11 <= n % 100 <= 13 else {1: "st", 2: "nd", 3: "rd"}.get(n % 10, "th")
                if suffix != match[2]:
                    raise ValueError(f"{lineno}: Invalid ordinal: {value}")
            elif key in DYNAMIC:
                if value != translated or not re.fullmatch(DYNAMIC[key], value):
                    raise ValueError(f"{lineno}: Modified {key} in translation")
                if key == "pct" and not 0 < float(value) <= 100:
                    raise ValueError(f"{lineno}: Invalid discount: {value}")
            else:
                word = normalize(value)
                if lexicon[key].setdefault(word, translated) != translated:
                    raise ValueError(f"{lineno}: Conflicting translation for {key}/{word}")
        support[template].add(tuple(values.values()))
    for template, examples in support.items():
        if len(examples) < 2:
            raise ValueError(f"Provide another distinct example for {template}")
    return lexicon, frames


def quote(text):
    return json.dumps(text, ensure_ascii=False)


def compile_model(path, name):
    records = []
    labels = {}
    label = None
    for n, line in enumerate(path.read_text(encoding="utf-8").splitlines(), 1):
        if line.startswith("#"):
            label = None
            if line.startswith("# @clause"):
                match = re.fullmatch(r"# @clause ([a-z]+)", line)
                if not match:
                    raise ValueError(f"{path}:{n}: Invalid clause label")
                label = match[1]
            continue
        if not line:
            continue
        en, ja = line.split("\t")
        source = parse(en)
        if label:
            key = template_for(source[0])
            if labels.setdefault(key, label) != label:
                raise ValueError(f"{path}:{n}: Conflicting clause labels for {key}")
        records.append((n, source, parse(ja)))
    lines = [f"-- Generated by tools/distill_chat.py from test/data/{path.name}.",
             "-- Edit the teacher pairs and regenerate. Only this file is loaded in ESO.",
             f"PBsTranslateX.{name} = {{"]
    lexicon, frames = train(records)
    lines.append("\tslots = {")
    for key, options in sorted(lexicon.items()):
        lines.append(f"\t\t[{quote(key)}] = {{")
        for word in sorted(options, key=lambda x: (-len(x), x)):
            lines.append(f"\t\t\t{{ {quote(word)}, {quote(options[word])} }},")
        lines.append("\t\t},")
    lines.extend(["\t},", "\tframes = {"])
    # Specific frames with more literal context take precedence.
    for source in sorted(frames, key=lambda f: (-sum(map(len, f[::2])), f)):
        fields = ", ".join(map(quote, source))
        label = f", {quote(labels[source])}" if source in labels else ""
        lines.append(f"\t\t{{ {{ {fields} }}, {quote(frames[source])}{label} }},")
    lines.append("\t},")
    print(f"{len(frames)} frames, {sum(map(len, lexicon.values()))} phrase mappings")
    print(f"{len(records)} bilingual examples")
    return "\n".join(lines + ["}", ""])


def compile_file():
    # Keep ambiguous zone shorthand out of the general English grammar.
    return compile_model(SOURCE, "ChatPatterns") + "\n" + compile_model(CYRO, "CyroPatterns")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true", help="verify the checked-in Lua file")
    args = parser.parse_args()
    content = compile_file()
    if args.check:
        if not TARGET.exists() or TARGET.read_text(encoding="utf-8") != content:
            raise SystemExit("ChatPatterns.lua is out of date")
    else:
        TARGET.write_text(content, encoding="utf-8")
