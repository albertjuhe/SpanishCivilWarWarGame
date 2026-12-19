import hashlib
import json
import os
import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
I18N = ROOT / "tools" / "i18n"
LANGUAGES = ["en", "ca"]
ESCAPES = {"n": "\n", "t": "\t", '"': '"', "\\": "\\", "'": "'"}
LETTER = re.compile(r"[A-Za-zÁÉÍÓÚÀÈÒÏÜÇáéíóúàèòïüçñÑ]")


def has_text(text):
    return bool(LETTER.search(re.sub(r"%[sd]", "", text)))


def read_literal(source, position):
    result = []
    position += 1
    while source[position] != '"':
        if source[position] == "\\":
            result.append(ESCAPES.get(source[position + 1], source[position + 1]))
            position += 2
        else:
            result.append(source[position])
            position += 1
    return "".join(result), position + 1


def literal_call(source, position):
    parts = []
    while True:
        while position < len(source) and (source[position].isspace() or source[position] == "\\"):
            position += 1
        if source[position] == '"':
            text, position = read_literal(source, position)
            parts.append(text)
        elif source[position] == "+" and parts:
            position += 1
        elif source[position] == ")" and parts:
            return "".join(parts)
        else:
            return None


def script_keys():
    keys = []
    for path in sorted(ROOT.glob("*.gd")):
        source = path.read_text()
        for match in re.finditer(r"(?<![A-Za-z_.])tr\(", source):
            text = literal_call(source, match.end())
            if text is not None:
                keys.append(text)
    menu = (ROOT / "menu.gd").read_text()
    for match in re.finditer(r'\[\["CAMPAIGN".*?\]\]:|\["Juegas.*?\]|\["Fácil.*?\]', menu, re.S):
        for literal in re.finditer(r'"((?:[^"\\]|\\.)*)"', match.group(0)):
            text, _ = read_literal(literal.group(0), 0)
            if not text.isupper():
                keys.append(text)
    board = (ROOT / "board.gd").read_text()
    for name in ["SIDE_NAMES", "SIDE_ADJECTIVES"]:
        block = re.search(r"const %s := \{(.*?)\}" % name, board, re.S).group(1)
        keys.extend(re.findall(r':\s*"([^"]+)"', block))
    return keys


def data_keys():
    keys = []
    for challenge in json.loads((ROOT / "data" / "challenges.json").read_text())["challenges"]:
        for field in ["title", "text", "hint", "lesson"]:
            if challenge.get(field):
                keys.append(challenge[field])
        keys.extend(goal["label"] for goal in challenge["goals"] if "label" in goal)
    for entry in json.loads((ROOT / "data" / "campaign_calendar.json").read_text()):
        keys.extend(entry[field] for field in ["date", "event", "nationalist", "republican"] if entry.get(field))
    for path in sorted(ROOT.glob("*.tscn")):
        for match in re.finditer(r'^(?:text|tooltip_text|title|ok_button_text) = "((?:[^"\\]|\\.)*)"', path.read_text(), re.M):
            keys.append(read_literal('"%s"' % match.group(1), 0)[0])
    return keys


def tutorial_keys():
    environment = dict(os.environ, HOME=os.environ.get("I18N_HOME", "/tmp"))
    output = subprocess.run(["godot", "--headless", "--path", str(ROOT), "--script", "res://tools/dump_tutorial_texts.gd"],
                            capture_output=True, text=True, env=environment, timeout=120).stdout
    line = next(line for line in output.splitlines() if line.startswith("TEXTS_JSON "))
    return json.loads(line[len("TEXTS_JSON "):])


def key_id(text):
    return hashlib.md5(text.encode()).hexdigest()[:10]


def escape(text):
    return text.replace("\\", "\\\\").replace("\n", "\\n").replace("\t", "\\t")


def unescape(text):
    return re.sub(r"\\(.)", lambda match: ESCAPES.get(match.group(1), match.group(1)), text)


def read_translations(path):
    result = {}
    if path.exists():
        for line in path.read_text().splitlines():
            match = re.match(r"([0-9a-f]{10})[ \t](.*)$", line)
            if match:
                result[match.group(1)] = unescape(match.group(2))
    return result


def main():
    keys = []
    for text in script_keys() + data_keys() + tutorial_keys():
        if has_text(text) and text not in keys:
            keys.append(text)
    with open(I18N / "es.tsv", "w") as output:
        for text in keys:
            output.write("%s\t%s\n" % (key_id(text), escape(text)))
    missing_total = 0
    for language in LANGUAGES:
        translations = read_translations(I18N / ("%s.tsv" % language))
        names = json.loads((I18N / ("%s_names.json" % language)).read_text()) if (I18N / ("%s_names.json" % language)).exists() else {}
        texts = {}
        missing = []
        for text in keys:
            identifier = key_id(text)
            if identifier in translations:
                lead = text[: len(text) - len(text.lstrip())]
                trail = text[len(text.rstrip()):]
                texts[text] = lead + translations[identifier].strip() + trail
                if re.findall(r"%[sd]", text) != re.findall(r"%[sd]", texts[text]):
                    print("  %s %s: los marcadores %%s/%%d no coinciden" % (language, identifier))
                    missing_total += 1
            else:
                missing.append(identifier)
        unused = sorted(set(translations) - {key_id(text) for text in keys})
        bundle = {"texts": texts, "unit_names": names.get("unit_names", []), "short_names": names.get("short_names", [])}
        (ROOT / "data" / "lang").mkdir(exist_ok=True)
        (ROOT / "data" / "lang" / ("%s.json" % language)).write_text(json.dumps(bundle, ensure_ascii=False, indent=1))
        print("%s: %d/%d traducidos, %d sin usar" % (language, len(texts), len(keys), len(unused)))
        for identifier in missing[: int(os.environ.get("SHOW_MISSING", "0"))]:
            print("  falta %s" % identifier)
        missing_total += len(missing)
    return 1 if missing_total and "--strict" in sys.argv else 0


if __name__ == "__main__":
    sys.exit(main())
