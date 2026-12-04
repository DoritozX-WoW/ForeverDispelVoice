"""指定ビルドの DB2 CSV から、採用した ID の根拠を再生成する。"""
import argparse
import csv
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
BUILD = "1.60.1.71139"
AURAS = {"sheep": {5, 12}, "fear": {7}, "nova": {26}, "silence": {27}, "hammer": {12},
         "control": {2}, "repent": {12}, "roots": {26}}


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("csv_dir", type=Path)
    args = parser.parse_args()

    def table(name):
        with (args.csv_dir / (name + ".csv")).open(encoding="utf-8-sig", newline="") as stream:
            return list(csv.DictReader(stream))

    names = {r["ID"]: r["Name_lang"] for r in table("SpellName")}
    ranks = {r["ID"]: r["NameSubtext_lang"] for r in table("Spell")}
    types = {r["SpellID"]: r["DispelType"] for r in table("SpellCategories") if r["DifficultyID"] == "0"}
    skills = {r["Spell"]: r["ClassMask"] for r in table("SkillLineAbility")}
    effects = table("SpellEffect")
    rows = re.findall(r'\{"(\w+)", "[^"]+", "[^"]+", \{([\d, ]+)\}\}', (ROOT / "Catalog.lua").read_text(encoding="utf8"))
    assert len(rows) == 8
    out = ROOT / "docs" / "spell-evidence.csv"
    with out.open("w", encoding="utf8", newline="") as f:
        writer = csv.writer(f, lineterminator="\n")
        writer.writerow(["build", "voice", "spellID", "name", "rank_or_variant", "dispelType", "effectAura",
                         "implicitTarget0", "skillLineClassMask", "triggered_by"])
        for voice, ids in rows:
            for spell in ids.split(", "):
                match = [r for r in effects if r["SpellID"] == spell and r["DifficultyID"] == "0"
                         and r["Effect"] == "6" and int(r["EffectAura"]) in AURAS[voice]]
                assert types[spell] == "1" and match, (spell, match)
                triggers = sorted({r["SpellID"] for r in effects if r["EffectTriggerSpell"] == spell}, key=int)
                writer.writerow([BUILD, voice, spell, names[spell], ranks[spell], types[spell], match[0]["EffectAura"],
                                 match[0]["ImplicitTarget_0"], skills.get(spell, ""), " ".join(triggers)])
    print(out)


if __name__ == "__main__":
    main()
