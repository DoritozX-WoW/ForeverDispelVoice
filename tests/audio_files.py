"""配布する全音声を復号し、長さ、形式、信号レベルを調べる。"""
from array import array
from concurrent.futures import ThreadPoolExecutor
from tempfile import TemporaryDirectory
from pathlib import Path
import subprocess
import sys
import wave

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "tools"))
from audio import ROOT, positions, voices


def inspect(path):
    data = path.read_bytes()
    assert data.startswith(b"OggS") and b"\x01vorbis" in data[:80], path
    with TemporaryDirectory() as tmp:
        wav = str(Path(tmp) / "clip.wav")
        decoded = subprocess.run(["oggdec", "-Q", "-o", wav, str(path)], capture_output=True, check=True)
        assert not decoded.stderr.strip(), (path, decoded.stderr)
        with wave.open(wav) as w:
            assert w.getframerate() == 24000 and w.getnchannels() == 1 and w.getsampwidth() == 2, path
            pcm = array("h", w.readframes(w.getnframes()))
            if sys.byteorder != "little":
                pcm.byteswap()
            length = len(pcm) / w.getframerate()
            assert 0.1 < length < 5 and 256 < max(map(abs, pcm)) < 32767, path
            return length


if __name__ == "__main__":
    files = [ROOT / "Voices" / lang / k / (p + ".ogg") for k, words in voices().items()
             for lang in words for p, _ in positions(lang)]
    assert len(set(files)) == 736
    with ThreadPoolExecutor(max_workers=6) as pool:
        lengths = list(pool.map(inspect, files))
    print(f"{len(files)} clips decoded, {min(lengths):.3f} to {max(lengths):.3f} seconds")
