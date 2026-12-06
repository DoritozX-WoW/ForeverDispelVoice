# Forever Dispel Voice

Hear “Group two, slot three, sheep” when a watched control aura lands. Standalone WoW Forever addon for interface 16001, in English and Simplified Chinese. Version 1.0.0 groups controls by effect. Offline tests passed. Live client checks are listed below. [简体中文](README.zhCN.md)

## Install and configure

Download the addon ZIP from Releases and extract it under `World of Warcraft/_forever_/Interface/AddOns/`. The TOC must be at `ForeverDispelVoice/ForeverDispelVoice_Forever.toc`. Fully restart WoW after installing new sound files. [Download](https://github.com/DoritozX-WoW/ForeverDispelVoice/releases)

Open **Esc → Settings → AddOns → Forever Dispel Voice → Open settings**, type `/fdv`, or left-click the minimap icon. Right-click the icon to toggle alerts. Drag it to save its position. Uncheck **Minimap icon** to hide it and type `/fdv minimap` to bring it back. Upgrade rules for previously independent ranks are in the [changelog](CHANGELOG.md).

Search by effect name. Each of the eight rows has one icon, checkbox, voice menu and preview button. Turning off **Frost nova** removes every rank’s registration for every watched unit once restrictions end. Changing a voice applies to the whole group. Under **Advanced settings**, add a client-recognized custom SpellID, then choose a voice and enable it. Custom spells start disabled and appear below the groups. Scroll or search by custom name or ID. Select a custom row to edit its phrase or delete it. Collapsing the section keeps enabled custom alerts active.

**Voice language** follows the client by default and can be set independently to Chinese or English. Toggle the addon, self, party, raid or spoken positions. Turning off positions plays the spell-only clip. Previews use the Master channel. Alerts indicate that a configured aura landed. Dispel cooldown, range and class eligibility are outside the trigger.

**Roster preview** lists names, unit tokens and positions from the most recent readable roster. Click a member to hear the selected spell at their position. Party 1–4 correspond to party1–4. Self is always “Self”. For raids, the third return of `GetRaidRosterInfo(index)` supplies the subgroup. Members are numbered in roster-index order **inside that subgroup**. The player occupies a slot and only registers once as player. Role-, class-, name- or manually sorted frames can place members elsewhere.

## Default catalog

| Voice | Enabled SpellIDs |
| --- | --- |
| Sheep | 118, 12824, 12825, 12826, 28271 (turtle), 28272 (pig), 434754 (odd melon) |
| Fear | 5782, 6213, 6215 |
| Frost nova | 122, 865, 6131, 10230 |
| Silence | 15487, 18469, 18498, 1329552 |
| Hammer of justice | 853, 5588, 5589, 10308 |
| Mind control | 605, 10911, 10912 |
| Repentance | 20066 |
| Roots | 339, 1062, 5195, 5196, 9852, 9853 plus Nature’s Grasp proc ranks 19975 through 19970 |

The installed Forever product reported build 1.60.1.71139. Each ID was checked against same-build DB2 exports for name, subtext, dispel type 1 (Magic) and a control aura effect. Nature’s Grasp links to six separate proc IDs. Both 18469 and 1329552 have a Counterspell silence aura in these tables. Which variant the server applies in a given fight still needs observation. Priest Psychic Scream is outside the default catalog. [Per-ID evidence](docs/spell-evidence.csv) · [Build-specific DB2](https://wago.tools/db2/SpellEffect?build=1.60.1.71139)

## Native audio and roster changes

One native `C_UnitAuras.AddAuraSound(Added, info)` registration binds each watched unit and spell to one complete OGG. Lua never queries a combat aura. Out of combat, roster and setting changes replace only affected paths. The worker prioritizes removal, attempts up to 20 mutations per frame, yields after about 2 ms of mutations and retries transient failures with backoff. A partially loaded raid roster temporarily retains only self coverage.

**A mid-combat swap can announce the previous position.** The mock kept “group 2, slot 3” attached to raid18 throughout lockdown and switched to “group 4, slot 3” after restrictions ended. Mid-fight joins, token reassignment or entering combat during initial registration can produce missing or stale calls. Settings, including disable, also take effect after restrictions end. Encounter, challenge or PvP match restrictions can outlast combat. If a battleground roster first becomes available under restriction, some or all members can lack registrations for that match. Safe logout or reload attempts to remove owned handles. Native handle lifetime during a restricted reload still needs live verification.

## Custom phrases and recordings

Each effect group or custom SpellID can use a built-in bank or your own recordings. Select the row and expand **Advanced settings**. The custom phrase label shows the ID to use when generating the pack. To generate a pack locally, install the Python dependencies in a virtual environment and extract the Kokoro v1.1 model archive. Set `FDV_KOKORO_DIR` to the extracted directory containing `model.onnx`. The game only needs the OGGs. [Model download and speaker mapping](https://k2-fsa.github.io/sherpa/onnx/tts/all/Chinese-English/kokoro-multi-lang-v1_1.html)

```sh
python -m pip install sherpa-onnx==2.0.3 soundfile==0.14.0 pyloudnorm==0.2.0 numpy
export FDV_KOKORO_DIR=/path/to/kokoro-multi-lang-v1_1
python tools/audio.py --custom 118 --locale enUS --text 'Polymorph'
```

Copy the resulting `Voices/enUS/custom-118-*/` directory to the same location in the installed addon. Restart the client, select Polymorph (pack 118 in a fresh profile), enter exactly `Polymorph`, click **Use custom phrase** and preview it. Wording and folder keys are locale-specific. You may replace the generated OGG files with your own licensed recordings using the same names. Each pack has 46 clips covering self, party 1–4, all 40 raid positions, and spell-only. Keep every recording under five seconds. Text entry selects an offline pack. The game engine plays the prepared file in combat.

## Verification

Lua 5.1 syntax, simulated registration and settings tests passed in both languages. The mock exercised 1,520 registrations, interleaved raid subgroups, self aliasing, partial batches interrupted by combat, changed settings, add/remove refusals, recovery and cleanup. All 736 Ogg Vorbis files decoded as non-silent mono audio, 0.38–2.33 seconds each. Decoded files measured −19.23 to −17.63 LUFS with maximum true peak approximately −1.03 dBTP (4× oversampling). Tests load the bundled launcher libraries in TOC order and exercise the settings category, search, scrolling, dropdowns, two voice languages, minimap dragging and recovery, and migration of conflicting rank settings and existing custom packs. For each group the tests toggle its checkbox and verify the exact native registrations removed and restored across 40 units.

| Pending in-game test | What to record |
| --- | --- |
| Settings and minimap | Open from Esc, /fdv and the minimap on both clients. Check layout, search, dropdowns, mouse wheel and Escape. Drag, reload, hide and restore the icon, then try collecting it with MBB. |
| PvP spell coverage | Have hostile players apply each rank and form. Check Nature’s Grasp, Counterspell and Shield Bash silences, Mind Control and disabling an entire group across ranks. |
| Audio and capacity | In both locales, compare real self/party/40-player calls with the preview and raid frame. Check pronunciation, simultaneous CC, registration refusals and frame time. |
| Mid-fight moves | Wait for Ready, enter combat, move or replace a member. Record token, actual sound and old/new positions before and after restrictions end. |
| State and UI | Try PvP preparation and match end, zoning, joining/leaving, custom pack, toggles, reload during/outside restrictions, logout/login. Check for missing or duplicate speech, taint and Lua errors. |

## Build and release

From the repository root on Linux or WSL:

```sh
sudo apt-get install lua5.1 vorbis-tools
luac5.1 -p Libs/*/*.lua Catalog.lua Core.lua Options.lua Minimap.lua tests/runtime.lua
lua5.1 tests/runtime.lua zhCN
lua5.1 tests/runtime.lua enUS
python3 tests/audio_files.py
python3 tools/package.py --tag v1.0.0
```

The ZIP and SHA-256 sidecar are written to `dist/`. Built-in OGGs are tracked, so packaging uses the validated assets. Regenerate all voice files with `python3 tools/audio.py`. To repeat the spell audit, download English CSV exports for SpellName, Spell, SkillLineAbility, SpellCategories and SpellEffect from Wago Tools for **1.60.1.71139**, save as `<table>.csv` in one directory and run `python3 tools/audit_spells.py /path/to/csv`.

Push the version tag to run tests, package the installable ZIP and publish a GitHub release. Stable tags publish as full releases. For the existing Forever Dispel Voice project on CurseForge, set the repository variable `CF_PROJECT_ID` to its numeric ID and the secret `CF_API_TOKEN` to an author upload token with write access. The workflow resolves the game version by its exact name 1.60.1 and uploads stable tags with release type Release. To publish later, run the release workflow manually **on the existing tag** with the CurseForge upload option. A new file may require CurseForge moderation. [CurseForge Upload API](https://support.curseforge.com/support/solutions/articles/9000197321-curseforge-upload-api)

## License and upstream credits

Copyright © 2026 Forever Dispel Voice contributors. Original addon code, scripts, phrases and distributed synthesized audio are licensed under GPL-3.0-only. The 736 mono Vorbis recordings use Kokoro-82M v1.1-zh with zf_001 (Chinese, selected in the listening comparison) and af_maple (US English), synthesized locally at 1.20× speed. The generator trims silence, shortens long pauses and targets −18 LUFS while limiting peaks. The model weights are Apache-2.0 and the model card credits LongMaoData for the Chinese voice data. The model and its dictionaries are build-time dependencies. The downloaded upstream model archive has SHA-256 `b78e1ac42b852e839cceaafbe88f66806bf5860992d1d7b9a3f2ad1198427aed`. [Project license](LICENSE) · [Model and data provenance](https://huggingface.co/hexgrad/Kokoro-82M-v1.1-zh) · [Embedded library notices](Libs/NOTICE.md)

- **DispelSound**, Gilde_Elternabend / matthiasbrohm, GPL v2. Reviewed Core.lua, Data.lua and Options.lua at commit 4228a3b. Its AddSlice resolves one selected sound per unit and sets a new SpellID for each registration in its batch. Its data groups harmful spells by dispel type, and its options use Blizzard Settings proxies. This project independently computes a file per unit/ID pair and tracks the resulting handle. [Upstream source](https://github.com/matthiasbrohm/DispelSound/tree/4228a3bf73070861f0d3363a8d1a11c8f788f328)
- **Dispel Alert**, Seti118, GPLv3. Reviewed the 0.8.1 distribution, including its group registration path and dispel-type sound selection. Both projects are acknowledged as design references. All distributed implementation, catalog and audio originate independently of their source and media. [Upstream distribution](https://www.curseforge.com/wow/addons/dispel-alert/files/8861134)
