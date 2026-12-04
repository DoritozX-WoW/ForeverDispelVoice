# Forever Dispel Voice

WoW Forever 专用驱散语音插件，Interface 16001。队友中了控制时，游戏引擎播放一条完整语音，例如「二队三号，羊」。支持 zhCN、enUS。当前为 v0.1.0-alpha.2，已做离线验证，游戏内验收待完成。[English](README.md)

## 安装与使用

1. 下载 Release 中的 `ForeverDispelVoice-v0.1.0-alpha.2.zip`，解压到 `World of Warcraft/_forever_/Interface/AddOns/`。确认目录为 `ForeverDispelVoice/ForeverDispelVoice_Forever.toc`。首次安装或添加新音频后，完整重启游戏。[GitHub Releases](https://github.com/DoritozX-WoW/ForeverDispelVoice/releases)
2. 通过 **ESC → 设置 → 插件 → Forever Dispel Voice → 打开设置**、输入 `/fdv` 或左键点击小地图图标打开设置。右键切换插件启停，拖动可保存位置。取消勾选「小地图图标」即可隐藏，输入 `/fdv minimap` 可恢复。升级会沿用原来的法术映射、自定义文本及开关。顶部控制总开关、自己、小队其他成员、团队其他成员和位置播报。关闭位置播报后只念技能。语音使用游戏的主音量通道。
3. 用名称或 SpellID 搜索，用鼠标滚轮或上下按钮浏览。每行代表一个精确 SpellID。点复选框启停该 ID，点图标或名称选中，从下拉菜单选择该 ID 的语音，点「试听」播放。不同等级可以独立开关或改音。提醒表示指定控制已施加，插件不判断距离、冷却或当前角色的驱散能力。
   「语音语言」默认跟随客户端，可独立切换为中文或英文。
4. 在 SpellID 输入框填入客户端可识别的正整数，点「添加 SpellID」。自定义项初始关闭，先选音库再勾选。选中自定义项后可删除。内置项可关闭。
5. 「队伍位置预览」显示最近一次可读取的名单、单位标识与播报位置。点击成员用当前选中技能试听该位置。回到法术列表后，试听仍使用所选位置。

## 默认技能与数据依据

| 技能语音 | 默认启用的精确 ID |
| --- | --- |
| 羊 | 118、12824、12825、12826、28271（龟）、28272（猪）、434754（奇异甜瓜） |
| 恐惧 | 5782、6213、6215 |
| 冰环 | 122、865、6131、10230 |
| 沉默 | 15487、18469、18498、1329552 |
| 制裁 | 853、5588、5589、10308 |
| 精神控制 | 605、10911、10912 |
| 忏悔 | 20066 |
| 缠绕 | 339、1062、5195、5196、9852、9853。自然之握触发 19975 至 19970，对应一至六级 |

对照本机国服安装的构建号 1.60.1.71139，用同构建的 SpellName、Spell、SkillLineAbility、SpellCategories、SpellEffect 五张 DB2 导出表逐项核对。38 项均有魔法驱散类型和对应控制光环效果。自然之握可从触发链找到实际根须 ID。18469 和 1329552 都有可驱散的反制沉默效果，具体实战使用哪一条需在游戏中确认。其他同名 NPC 技能及仅含占位效果的记录未收入默认表。[逐项证据](docs/spell-evidence.csv) · [71139 法术分类数据](https://wago.tools/db2/SpellCategories?build=1.60.1.71139)

## 队伍顺序与战斗限制

自己始终只注册 `player`。五人小队的「小队一至四号」对应 `party1..party4`，自己单独播报。团队按 `raid1..raid40` 遍历，通过 `GetRaidRosterInfo(index)` 第三个返回值确定真实小队，在每个小队内按遍历顺序编号。自己占队内位置。按职业、职责、姓名或自定义顺序排列的框架可能显示不同顺序，请用预览核对。

脱离限制时，每个单位和启用的 SpellID 各向 `C_UnitAuras.AddAuraSound` 提交一个完整 OGG 路径。移除旧句柄后再添加替代项，每帧最多处理 20 次注册或移除，约 2 毫秒后让出该帧。注册遭拒会单独重试。战斗、首领、挑战或 PvP 限制期间延后更新，期间的开关调整也会延迟生效。

**战斗中换队可能报旧号。** 模拟测试把原「二队三号」与另一成员换队，锁定期间旧路径仍指向「二队三号」，解除限制后该 token 更新为「四队三号」。新入队成员可能漏报，token 换人也可能错报。名单不齐时先保留自己，稍后重试。进入战斗前尚未完成的注册可能漏报。如果 PvP 限制持续整场，更新也会等到比赛限制结束。退出或重载时会在允许的情况下清理本次会话的句柄；受限重载后的引擎句柄寿命需实测。

## 自定义语音内容

添加自定义 SpellID 后可以直接选用任何内置音库。要改成自己的措辞，先在 Python 虚拟环境中安装依赖，下载并解压 Kokoro 模型，将 `FDV_KOKORO_DIR` 指向含 `model.onnx` 的目录。生成在本机完成，游戏只读取 OGG。[模型下载](https://k2-fsa.github.io/sherpa/onnx/tts/all/Chinese-English/kokoro-multi-lang-v1_1.html)

在插件目录执行以下命令，为 118 生成「变羊」。

```sh
python -m pip install sherpa-onnx==2.0.3 soundfile==0.14.0 pyloudnorm==0.2.0 numpy
export FDV_KOKORO_DIR=/path/to/kokoro-multi-lang-v1_1
python tools/audio.py --custom 118 --locale zhCN --text '变羊'
```

将生成的 `Voices/zhCN/custom-118-*/` 放入已安装插件相同相对路径，重启客户端，在 118 的文本框输入完全相同的「变羊」，点「使用自定义语音」并试听。每种语言单独生成和保存。也可自行录制并替换这个目录中的完整 OGG，文件名与生成目录一致。每个音库有 `self`、`p1..p4`、`g1s1..g8s5`、`plain` 共 46 条；每条应短于五秒。游戏不会把设置框里的文本即时合成语音。

## 离线验证与实机验收

Lua 5.1 语法及双语言模拟通过。模拟覆盖 40 人、1,520 项注册、换队、战斗打断批次、增删失败后的恢复、重复名单事件、总开关清理、自定义法术及设置面板。736 条 Ogg Vorbis 已逐一解码，时长 0.38–2.33 秒，响度 −19.23 至 −17.63 LUFS，最高真峰值约 −1.03 dBTP。双语测试按 TOC 顺序载入实际随包库，覆盖 ESC 分类、搜索、滚动、下拉菜单、语音语言切换、小地图位置保存和恢复，以及旧版配置迁移。以下项目待客户端实测。

| 游戏内待验项目 | 检查方法 |
| --- | --- |
| 设置入口和图标 | 分别从 ESC、命令和小地图打开设置，检查两种语言的排版、搜索、下拉菜单和滚动。用 MBB 收纳，检查拖动位置、重载持久性、隐藏与恢复。 |
| 等级、变体和真实触发 ID | 用敌对玩家逐级施放，分别检查变形变体、自然之握、反制及盾击沉默、精神控制。逐 ID 禁用，确认相邻等级继续播报。 |
| 自己、五人、四十人 | 在两种客户端语言试听并施放，对照团框与位置预览。自己应只响一次，核对四十人满载时的注册成功率、卡顿、多人同时受控时的可辨性。 |
| 战斗中换队 | 先等「注册完成」，进战后换队或换人；记录同一 token 的实际播报与预览，脱战并解除限制后再次施放。 |
| 设置、重载、限制 | 覆盖跨区、进退组、PvP 开始与结束、当前名单不全、关闭后重进、受限与非受限重载。检查重复播报、漏报、Taint、Lua 错误及自定义音频路径和发音。 |

## 许可证、构建与发布

原创代码和随包合成 OGG 采用 GPL-3.0-only，版权归 2026 Forever Dispel Voice contributors。中文采用试听选定的 A（zf_001），英文采用 af_maple。Kokoro-82M v1.1-zh 以 1.20 倍速离线合成，去除多余静音、缩短长停顿，以 −18 LUFS 为响度目标并限制峰值。模型采用 Apache-2.0，中文数据来源见模型卡。随包 OGG 可按项目许可证公开再分发。[模型卡](https://huggingface.co/hexgrad/Kokoro-82M-v1.1-zh) · [随包库说明](Libs/NOTICE.md)参考了 Gilde_Elternabend 的 DispelSound 和 Seti118 的 Dispel Alert，两者的代码、媒体与数据文件均未打入本包。详细源码分析、构建命令和 CurseForge 上传条件见英文 README。[LICENSE](LICENSE) · [构建与发布](README.md#build-and-release) · [DispelSound](https://github.com/matthiasbrohm/DispelSound) · [Dispel Alert](https://www.curseforge.com/wow/addons/dispel-alert)
