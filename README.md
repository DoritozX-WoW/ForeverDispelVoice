# Forever Dispel Voice

Hear “Group two, slot three, sheep” when a watched control aura lands. Standalone WoW Forever addon for interface 16001, in English and Simplified Chinese. Alpha v0.1.0-alpha.1 has passed offline tests. Live client acceptance is pending. [简体中文](README.zhCN.md)

## Install and configure

Download the addon ZIP from Releases and extract it under `World of Warcraft/_forever_/Interface/AddOns/`. The TOC must be at `ForeverDispelVoice/ForeverDispelVoice_Forever.toc`. Fully restart WoW after installing new sound files. [Download](https://github.com/DoritozX-WoW/ForeverDispelVoice/releases)

Open `/fdv`. Toggle the addon, self, other party members, other raid members, or spoken positions. Turning off positions plays a spell-only clip. Each row has an icon, localized spell name, exact SpellID and its own checkbox. Select a row, cycle **Voice** and use **Preview voice** to hear it on the Master channel. Add a client-recognized SpellID, select a voice and enable it. Custom IDs start disabled and can be deleted. Alerts indicate that a configured aura landed. Dispel cooldown, range and class eligibility are outside the trigger.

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

The installed Forever product reported build 1.60.1.71139. Each ID was checked against same-build DB2 exports for name, subtext, dispel type 1 (Magic) and a control aura effect. Nature’s Grasp links to six separate proc IDs. Both 18469 and 1329552 have a Counterspell silence aura in these tables. Which variant the server applies in a given fight still needs observation. Independent switches cover each rank and variant. [Per-ID evidence](docs/spell-evidence.csv) · [Build-specific DB2](https://wago.tools/db2/SpellEffect?build=1.60.1.71139)

## Native audio and roster changes

One native `C_UnitAuras.AddAuraSound(Added, info)` registration binds each watched unit and spell to one complete OGG. Lua never queries a combat aura. Out of combat, roster and setting changes replace only affected paths. The worker prioritizes removal, attempts up to 20 mutations per frame, yields after about 2 ms of mutations and retries transient failures with backoff. A partially loaded raid roster temporarily retains only self coverage.

**A mid-combat swap can announce the previous position.** The mock kept “group 2, slot 3” attached to raid18 throughout lockdown and switched to “group 4, slot 3” after restrictions ended. Mid-fight joins, token reassignment or entering combat during initial registration can produce missing or stale calls. Settings, including disable, also take effect after restrictions end. Encounter, challenge or PvP match restrictions can outlast combat. If a battleground roster first becomes available under restriction, some or all members can lack registrations for that match. Safe logout or reload attempts to remove owned handles. Native handle lifetime during a restricted reload still needs live verification.

## Custom phrases and recordings

Each ID can use a built-in bank or your own complete recordings. From the addon folder, using Linux or WSL with Python 3.9+, eSpeak NG and vorbis-tools installed:

```sh
python3 tools/audio.py --custom 118 --locale enUS --text 'Polymorph'
```

Copy the resulting `Voices/enUS/custom-118-*/` directory to the same location in the installed addon. Restart the client, select 118, enter exactly `Polymorph`, click **Use custom phrase** and preview it. Wording and folder keys are locale-specific. You may replace the generated OGG files with your own licensed recordings using the same names. Each pack has 46 clips covering self, party 1–4, all 40 raid positions, and spell-only. Keep every recording under five seconds. Text entry selects an offline pack. The game engine plays the prepared file in combat.

## Verification

Lua 5.1 syntax, simulated registration and settings tests passed in both languages. The mock exercised 1,520 registrations, interleaved raid subgroups, self aliasing, partial batches interrupted by combat, changed settings, add/remove refusals, recovery and cleanup. All 736 Ogg Vorbis files decoded as non-silent mono audio, 0.697–3.242 seconds.

| Pending in-game test | What to record |
| --- | --- |
| PvP spell coverage | Have hostile players apply each rank and form. Check Nature’s Grasp, Counterspell and Shield Bash silences, Mind Control and independent rank toggles. |
| Audio and capacity | In both locales, compare real self/party/40-player calls with the preview and raid frame. Check pronunciation, simultaneous CC, registration refusals and frame time. |
| Mid-fight moves | Wait for Ready, enter combat, move or replace a member. Record token, actual sound and old/new positions before and after restrictions end. |
| State and UI | Try PvP preparation and match end, zoning, joining/leaving, custom pack, toggles, reload during/outside restrictions, logout/login. Check for missing or duplicate speech, taint and Lua errors. |

## Build and release

From the repository root on Linux or WSL:

```sh
sudo apt-get install lua5.1 vorbis-tools espeak-ng
luac5.1 -p Catalog.lua Core.lua Options.lua tests/runtime.lua
lua5.1 tests/runtime.lua zhCN
lua5.1 tests/runtime.lua enUS
python3 tests/audio_files.py
python3 tools/package.py --tag v0.1.0-alpha.1
```

The ZIP and SHA-256 sidecar are written to `dist/`. Built-in OGGs are tracked, so packaging uses the validated assets. Regenerate all voice files with `python3 tools/audio.py`. To repeat the spell audit, download English CSV exports for SpellName, Spell, SkillLineAbility, SpellCategories and SpellEffect from Wago Tools for **1.60.1.71139**, save as `<table>.csv` in one directory and run `python3 tools/audit_spells.py /path/to/csv`.

Push the version tag to run tests, package the installable ZIP and publish a GitHub prerelease. For CurseForge, create a dedicated project, set the repository variable `CF_PROJECT_ID` to its numeric ID and the secret `CF_API_TOKEN` to an author upload token with write access. The workflow resolves the game version by its exact name 1.60.1 and uploads an alpha. To publish later, run the release workflow manually **on the existing tag** with the CurseForge upload option. A new project or file may require CurseForge moderation. [CurseForge Upload API](https://support.curseforge.com/support/solutions/articles/9000197321-curseforge-upload-api)

## License and upstream credits

Copyright © 2026 Forever Dispel Voice contributors. Original addon code, scripts, phrases and distributed synthesized audio are licensed under GPL-3.0-only. Generated locally using eSpeak NG 1.51 formant voices and oggenc 1.4.2. The words, generation code and bank layout are included. No external recordings or synthesizer binaries are bundled. [License](LICENSE) · [eSpeak NG](https://github.com/espeak-ng/espeak-ng)

- **DispelSound**, Gilde_Elternabend / matthiasbrohm, GPL v2. Reviewed Core.lua, Data.lua and Options.lua at commit 4228a3b. Its AddSlice resolves one selected sound per unit and sets a new SpellID for each registration in its batch. Its data groups harmful spells by dispel type, and its options use Blizzard Settings proxies. This project independently computes a file per unit/ID pair and tracks the resulting handle. [Upstream source](https://github.com/matthiasbrohm/DispelSound/tree/4228a3bf73070861f0d3363a8d1a11c8f788f328)
- **Dispel Alert**, Seti118, GPLv3. Reviewed the 0.8.1 distribution, including its group registration path and dispel-type sound selection. Both projects are acknowledged as design references. All distributed implementation, catalog and audio originate independently of their source and media. [Upstream distribution](https://www.curseforge.com/wow/addons/dispel-alert/files/8861134)
