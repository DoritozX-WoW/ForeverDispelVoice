"""Forever 用の位置付き音声をオフラインで生成する。"""
import argparse
from functools import lru_cache
import os
from pathlib import Path
import re
import tempfile

ROOT = Path(__file__).resolve().parents[1]
LANGS = ("zhCN", "enUS")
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


def engine(directory):
    import sherpa_onnx as so
    kokoro = so.OfflineTtsKokoroModelConfig(
        model=str(directory / "model.onnx"), voices=str(directory / "voices.bin"),
        tokens=str(directory / "tokens.txt"), data_dir=str(directory / "espeak-ng-data"),
        lexicon=",".join(str(directory / f"lexicon-{lang}.txt") for lang in ("us-en", "zh")),
    )
    return so.OfflineTts(so.OfflineTtsConfig(model=so.OfflineTtsModelConfig(kokoro=kokoro, num_threads=4)))


def synthesize(tts, text, speaker):
    import numpy as np
    import pyloudnorm as pyln

    audio = tts.generate(text, sid=speaker, speed=1.20)
    rate = audio.sample_rate
    pcm = np.asarray(audio.samples, dtype=np.float64)
    # 無音判定は短い窓で行い、子音の前後に余白を残す。
    hop = rate // 100
    blocks = np.pad(pcm, (0, (-len(pcm)) % hop)).reshape(-1, hop)
    active = np.flatnonzero(np.max(np.abs(blocks), axis=1) > 0.006)
    if not len(active):
        raise ValueError(f"Silent synthesis: {text}")
    groups = np.split(active, np.where(np.diff(active) > 16)[0] + 1)
    parts = [pcm[max(0, g[0] - 2) * hop:(g[-1] + 4) * hop] for g in groups]
    samples = parts[0]
    for part in parts[1:]:
        samples = np.concatenate((samples, np.zeros(4 * hop), part))
    for edge in (samples[:hop], samples[::-1][:hop]):
        edge *= np.linspace(0, 1, len(edge))
    if not 0.1 < len(samples) / rate < 5:
        raise ValueError(f"Unsupported duration: {text}")
    meter = pyln.Meter(rate)
    # 大きい瞬間ピークだけを滑らかに抑え、短い合図も同じ音量に揃える。
    for _ in range(4):
        padded = np.pad(samples, (0, max(0, int(0.4 * rate) - len(samples))))
        loudness = meter.integrated_loudness(padded)
        samples *= 10 ** ((-18 - loudness) / 20)
        if np.max(np.abs(samples)) <= 0.8:
            break
        hot = np.abs(samples) > 0.65
        samples[hot] = np.sign(samples[hot]) * (0.65 + 0.15 * np.tanh((np.abs(samples[hot]) - 0.65) / 0.15))
    return samples, rate


def write_clip(path, samples, rate):
    import soundfile as sf
    path.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.NamedTemporaryFile(dir=path.parent, suffix=".ogg", delete=False) as out:
        name = Path(out.name)
    try:
        sf.write(name, samples, rate, format="OGG", subtype="VORBIS")
        name.replace(path)
    finally:
        name.unlink(missing_ok=True)


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--custom", type=int)
    parser.add_argument("--locale", choices=LANGS)
    parser.add_argument("--text")
    parser.add_argument("--output", type=Path, default=ROOT / "Voices")
    parser.add_argument("--model-dir", type=Path, default=os.environ.get("FDV_KOKORO_DIR"))
    parser.add_argument("--zh-speaker", type=int, choices=range(3, 58), default=3)
    args = parser.parse_args()
    if not args.model_dir:
        parser.error("Supply --model-dir or FDV_KOKORO_DIR (kokoro-multi-lang-v1_1)")
    catalog = voices()
    if args.custom is not None or args.text is not None:
        if not (args.custom and 0 < args.custom <= 2147483647 and args.locale and args.text and args.text.strip() == args.text):
            parser.error("Supply --custom ID --locale enUS|zhCN --text PHRASE (no surrounding spaces)")
        catalog = {custom_key(args.custom, args.text): {args.locale: args.text}}
    jobs = [(lang, word, prefix, args.output / lang / key / (pos + ".ogg"))
            for key, words in catalog.items() for lang, word in words.items()
            if not args.locale or lang == args.locale
            for pos, prefix in positions(lang)]
    tts = engine(args.model_dir)

    @lru_cache(maxsize=128)
    def english_part(text):
        for number, token in enumerate("zero one two three four five six seven eight".split()):
            text = re.sub(rf"\b{number}\b", token, text)
        return synthesize(tts, text.rstrip(".!?") + ".", 0)

    for lang, word, prefix, path in jobs:
        if lang == "zhCN":
            samples, rate = synthesize(tts, prefix + "，" + word if prefix else word, args.zh_speaker)
        else:
            import numpy as np
            samples, rate = english_part(word)
            if prefix:
                # 位置と効果名を個別に発音し、戦闘用には一つの完結した音声にする。
                lead, _ = english_part(prefix)
                samples = np.concatenate((lead, np.zeros(round(0.07 * rate)), samples))
            if len(samples) >= 5 * rate:
                raise ValueError(f"Unsupported duration: {prefix} {word}")
        write_clip(path, samples, rate)
    print(f"{len(jobs)} Ogg Vorbis clips in {args.output}")


if __name__ == "__main__":
    main()
