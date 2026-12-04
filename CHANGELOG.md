# v0.1.0-alpha.2

WoW Forever (16001). Open settings from Esc → Settings → AddOns, the minimap or `/fdv`. Search and scroll spells, assign a voice per SpellID with the dropdown and switch the spoken language independently. The draggable minimap launcher can toggle alerts, save its position and be restored with `/fdv minimap`.

All 736 clips now use locally generated neural voices at 1.20× speed. Chinese uses the selected zf_001 voice and English uses af_maple. Saved spell choices, custom pack paths and native positional aura registrations remain compatible. Lua, dual-language simulated UI and combat tests, audio decoding and install-archive checks cover this release. In-game playback, UI, MBB and PvP acceptance are pending.

新增 ESC 设置入口和可拖动的小地图图标。法术列表支持滚动、名称和 ID 搜索、逐 ID 下拉选音。736 条中英语音已全部重制，支持独立切换播报语言。升级沿用原配置与自定义音频。真实客户端验收项目见中英文 README。

# v0.1.0-alpha.1

First standalone WoW Forever (16001) alpha. Adds native, position-aware dispel voice alerts for 38 exact spell IDs across eight PvP controls. Includes 736 zhCN/enUS Ogg Vorbis clips, per-ID settings, a roster preview, offline custom voice generation and batched registration.

首次独立 Alpha。支持精确 SpellID、团队位置播报、自定义语音和试听。战斗或比赛限制期间换队可能报旧号，限制解除后更新。

Offline Lua, API mock and audio validation passed. Live native playback, PvP variants, restricted reload and raid swaps remain pending. [English README](README.md) · [中文说明](README.zhCN.md)
