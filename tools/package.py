"""検証済みの配布対象だけを再現可能な ZIP に収める。"""
import argparse
import hashlib
from pathlib import Path
import re
import zipfile
from audio import ROOT, positions, voices


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--tag")
    args = parser.parse_args()
    toc = "ForeverDispelVoice_Forever.toc"
    ver = re.search(r"^## Version: ([\w.-]+)$", (ROOT / toc).read_text(encoding="utf8"), re.M)[1]
    tag = "v" + ver
    if args.tag and args.tag != tag:
        raise SystemExit("Tag and TOC version differ")
    scripts = [line.strip().replace("\\", "/") for line in (ROOT / toc).read_text(encoding="utf8").splitlines()
               if line.strip() and not line.startswith("#")]
    files = [toc, *scripts, "README.md", "README.zhCN.md", "LICENSE", "Libs/LICENSE-Ace3.txt",
             "Libs/NOTICE.md", "CHANGELOG.md", "docs/spell-evidence.csv", "tools/audio.py"]
    clips = [f"Voices/{lang}/{voice}/{pos}.ogg" for voice, words in voices().items()
             for lang in words for pos, _ in positions(lang)]
    dest = ROOT / "dist"
    dest.mkdir(exist_ok=True)
    path = dest / f"ForeverDispelVoice-{tag}.zip"
    with zipfile.ZipFile(path, "w") as z:
        for name in sorted(files + clips):
            data = (ROOT / name).read_bytes()
            if name.endswith(".ogg"):
                assert data.startswith(b"OggS"), name
            else:
                data = data.replace(b"\r\n", b"\n")
            info = zipfile.ZipInfo("ForeverDispelVoice/" + name, (2026, 1, 1, 0, 0, 0))
            info.create_system = 3
            info.external_attr = 0o100644 << 16
            z.writestr(info, data, compress_type=zipfile.ZIP_STORED)
    with zipfile.ZipFile(path) as z:
        assert z.testzip() is None
        prefix = "ForeverDispelVoice/"
        assert set(z.namelist()) == {prefix + name for name in files + clips}
        for script in scripts:
            assert z.getinfo(prefix + script).file_size > 0
    digest = hashlib.sha256(path.read_bytes()).hexdigest()
    path.with_suffix(".zip.sha256").write_bytes(f"{digest}  {path.name}\n".encode())
    print(path.name, len(clips), "OGGs", digest)


if __name__ == "__main__":
    main()
