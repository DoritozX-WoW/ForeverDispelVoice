# v1.0.0

Eight effect rows now control all 38 verified Magic aura IDs. Each row has one toggle, voice menu and preview. Search by effect name. Advanced settings contain custom SpellIDs and phrase packs. Registrations still use exact aura IDs and update when client restrictions allow. The 736 recordings, position calls and minimap controls carry over.

**Upgrade from alpha.** A group starts disabled if any saved rank was explicitly off. Otherwise it starts enabled, including on a fresh install. In the order listed in the [catalog](Catalog.lua), the first rank with a valid voice different from its group's default supplies the group's voice, even if that rank was off. When no rank overrides the voice, the group uses its default. The chosen rank's bilingual phrases and original pack ID are used for the whole group (the first rank supplies the pack ID when all voices are default). Other conflicting rank settings are superseded. User-added IDs keep their individual switches, voices and pack paths. Global switches, language, scopes, position and minimap preferences carry over. Subsequent logins use the saved group settings.

八种效果各占一行，每行可直接开关、选音和试听。关闭冰环会撤销四个等级的注册。战斗或比赛限制期间，更改在解除限制后应用。自定义 SpellID 和文本音库移入可折叠的高级设置。原有 736 条录音、位置播报和小地图操作继续沿用。

**从 Alpha 升级。** 同组只要有一项曾明确关闭，整组初始关闭，其余情况默认开启。若旧版改过语音，按[法术表](Catalog.lua)顺序取第一个使用有效非默认语音的等级，即使该等级曾关闭。沿用该等级的中英文文本和音库 ID。若全组都用默认语音，则采用默认音库，自定义录音目录沿用第一个等级的 ID。组内其他冲突配置由该选择覆盖。用户添加的 SpellID 保留独立开关、语音和目录。总开关、监控范围、语音语言、位置播报和小地图设置均保留。后续登录直接读取分组配置。

Lua 5.1, bilingual simulated UI, migration, exact registration and archive checks passed. Real Forever playback, restricted reloads, PvP variants and minimap collection still need in-game verification. 客户端待验项目见[中文说明](README.zhCN.md)。

# v0.1.0-alpha.2

WoW Forever (16001). Open settings from Esc → Settings → AddOns, the minimap or `/fdv`. Search and scroll spells, assign a voice per SpellID with the dropdown and switch the spoken language independently. The draggable minimap launcher can toggle alerts, save its position and be restored with `/fdv minimap`.

All 736 clips now use locally generated neural voices at 1.20× speed. Chinese uses the selected zf_001 voice and English uses af_maple. Saved spell choices, custom pack paths and native positional aura registrations remain compatible. Lua, dual-language simulated UI and combat tests, audio decoding and install-archive checks cover this release. In-game playback, UI, MBB and PvP acceptance are pending.

新增 ESC 设置入口和可拖动的小地图图标。法术列表支持滚动、名称和 ID 搜索、逐 ID 下拉选音。736 条中英语音已全部重制，支持独立切换播报语言。升级沿用原配置与自定义音频。真实客户端验收项目见中英文 README。

# v0.1.0-alpha.1

First standalone WoW Forever (16001) alpha. Adds native, position-aware dispel voice alerts for 38 exact spell IDs across eight PvP controls. Includes 736 zhCN/enUS Ogg Vorbis clips, per-ID settings, a roster preview, offline custom voice generation and batched registration.

首次独立 Alpha。支持精确 SpellID、团队位置播报、自定义语音和试听。战斗或比赛限制期间换队可能报旧号，限制解除后更新。

Offline Lua, API mock and audio validation passed. Live native playback, PvP variants, restricted reload and raid swaps remain pending. [English README](README.md) · [中文说明](README.zhCN.md)
