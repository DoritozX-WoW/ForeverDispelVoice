"""Forever 用の位置付き音声をオフラインで生成する。"""
import argparse
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
import re
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parents[1]
LANGS = {"zhCN": "cmn-latn-pinyin", "enUS": "en-us"}
NUM = "零一二三四五六七八"


def voices():
    rows = re.findall(r'\{"(\w+)", "([^"]+)", "([^"]+)", \{[\d, ]+\}\}', (ROOT / "Catalog.lua").read_text(encoding="utf8"))
    if len(rows) != 8:
        raise ValueError("Unexpected voice catalog")
    return {k: {"zhCN": zh, "enUS": en} for k, zh, en in rows}


def positions(lang):
    zh = lang == "zhCN"
    yield "plain", ""
    yield "self", "自己" if zh else "Self"
    for slot in range(1, 5):
        yield f"p{slot}", f"小队{NUM[slot]}号" if zh else f"Party {slot}"
    for group in range(1, 9):
        for slot in range(1, 6):
            yield f"g{group}s{slot}", f"{NUM[group]}队{NUM[slot]}号" if zh else f"Group {group}, slot {slot}"


def custom_key(spell, text):
    value = 0
    for byte in text.encode():
        value = (value * 31 + byte) % 2147483647
    return f"custom-{spell}-{value:08x}"


def render(args):
    lang, word, prefix, path = args
    import wave
    phrase = (prefix + ("，" if lang == "zhCN" else ", ") if prefix else "") + word
    path.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory() as tmp:
        wav = Path(tmp) / "voice.wav"
        subprocess.run(["espeak-ng", "-b", "1", "-v", LANGS[lang], "-s", "168", "-w", str(wav), "--stdin"], input=(phrase + "\n").encode(), check=True)
        with wave.open(str(wav)) as sound:
            if not 0.1 < sound.getnframes() / sound.getframerate() < 4.95:
                raise ValueError(f"Audio exceeds native limit: {phrase}")
        with tempfile.NamedTemporaryFile(dir=path.parent, suffix=".ogg", delete=False) as out:
            name = Path(out.name)
        try:
            subprocess.run(["oggenc", "-Q", "-q", "3", "-o", str(name), str(wav)], check=True)
            name.replace(path)
        finally:
            name.unlink(missing_ok=True)


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--custom", type=int)
    parser.add_argument("--locale", choices=LANGS)
    parser.add_argument("--text")
    parser.add_argument("--output", type=Path, default=ROOT / "Voices")
    args = parser.parse_args()
    catalog = voices()
    if args.custom is not None or args.text is not None:
        if not (args.custom and 0 < args.custom <= 2147483647 and args.locale and args.text and args.text.strip() == args.text):
            parser.error("Supply --custom ID --locale enUS|zhCN --text PHRASE (no surrounding spaces)")
        catalog = {custom_key(args.custom, args.text): {args.locale: args.text}}
    jobs = [(lang, word, prefix, args.output / lang / key / (pos + ".ogg"))
            for key, words in catalog.items() for lang, word in words.items()
            if not args.locale or lang == args.locale
            for pos, prefix in positions(lang)]
    with ThreadPoolExecutor(max_workers=4) as pool:
        list(pool.map(render, jobs))
    print(f"{len(jobs)} Ogg Vorbis clips in {args.output}")


if __name__ == "__main__":
    main()
