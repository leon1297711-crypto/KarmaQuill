# STATE — Karma & Quill v4.0「油画五门镇」24 小时轮次状态

- project: `D:\KarmaQuill-godot`
- round: 4
- status: `ready_for_round_5`
- next_round: 5
- next_task: `R05 Blender 油画五门镇：tools/blender_town_painted.py → assets/models/five_gates_town.glb（半径 8 石板广场、5 门地标、歪屋、煤气灯、码头、书堆；预览渲染；≤140MB、20万–40万 tris）`
- carry_over: []
- blockers: []
- last_verified: 2026-12-26 04:26 +08:00（R04：Blender 生成 `study_island_painted.glb` 157,015 tris / 27.14 MB；`godot --headless --import` exit 0 无错；`verify_v4.ps1` PASS：data PASS / smoke 79 PASS / e2e skipped；预览图自查 2 轮通过）
- last_green_commit: `b670b3b`（R04 Blender 油画书桌岛：`blender_painted_common.py` + `blender_study_painted.py` + `study_island_painted.glb`；verify PASS）
- lock: none
- backup_v31: `backup/v3.1_before_v4/`（build：KarmaQuill.exe + KarmaQuill.pck + 使用说明 + 用户存档副本；project：scripts/scenes/data/tools/docs + 配置）
- data_baseline: `docs/v4/24h/data_baseline.json`（game_data.json / real_data.json / data_manifest.json 哈希锁定；data/crpg_data.json 可扩展但 5 NPC / 5 书页不得删）
- verify: `pwsh -NoProfile -File D:\KarmaQuill-godot\tools\verify_v4.ps1`（加 `-Full` 跑 e2e）
- schedule: 2026-12-26 00:07 起每小时第 7 分钟，共 24 轮（R01–R24），本地运行，任务时区 Asia/Shanghai，最后触发 2026-12-26 23:07
- cron_created: 2026-12-25 22:57 +08:00（Active；RRULE HOURLY COUNT=24；next_trigger 2026-12-26 00:07）
- frozen: false

## 轮次进度

| 轮次 | 状态 | 摘要 |
| --- | --- | --- |
| R0 | done | 备份 v3.1、基线数据/校验脚本、ART_BIBLE/GAME_DESIGN/PLAN/MASTER_PROMPT、基线验证 PASS |
| R01 | done | 油画后处理基础：`shaders/painterly.gdshader`（Kuwahara+Sobel 墨线+色板+颗粒+暗角）+ `scripts/Painterly.gd`（CanvasLayer 0，UI 之上不糊）+ Scene3D 参数接口/画质映射（低关/中2/高3/极致4）；verify PASS；截图与开关对比已存 `docs/screenshots/v4_round-01_*` |
| R02 | done | UI 主题与组件库 v4：`tools/gen_ui_art_v4.py` → `assets/ui_v4/` 28 件 PNG + manifest；`UiKitV4.gd`（KQUiV4）+ `scripts/ui_v4/` 8 组件（PaperPanel/InkButton/InkTabs/XPBar/SkillRow/PortraitFrame/VoiceColumn/DieRoll）；旧 `UiKit.gd` 未改；e2e 合成鼠标改为先 `Input.warp_mouse` 同步 OS 光标；verify -Full PASS（79 smoke + 50 e2e）、ui_v4_probe 65/65；截图 `v4_round-02_components.png` |
| R03 | done | 全页面换皮：`Game.gd` 加 v4 reskin walker（旧纸 `paper_sheet` / 墨绿 `paper_dark`、墨线按钮、药丸、进度条、输入框、分隔线、调色板换墨）；手工重做顶栏（KQInkButton 导航，active=primary 赭金）、启动页（跳过 walker，v4 标题/三按钮/纸色导师卡）、启动台（旧纸委托案卷 banner、纸色 4 统计卡与 4 功能卡）、写作台统计色；CRPG 对话/奖励/冒险手册/弹窗动态 reskin；历史 palette 近色冲突（C_ORANGE_LIGHT≈C_LAMP）修正；verify -Full PASS（79 smoke + 50 e2e），截图 `docs/screenshots/v4_round-03_{launch,home,campaign,studio,archive,real,adventure,settings}.png` 自查 2 轮通过 |
| R04 | done | Blender 油画书桌岛：`tools/blender_painted_common.py`（3 阶色笔触贴图/几何/导出/预览工具，`painted_tex/` 36 PNG 可重建）+ `tools/blender_study_painted.py` → `assets/models/study_island_painted.glb`（157,015 tris / 157,728 verts / 1,016 meshes / 46 mats / 27.14 MB，≤90MB 且 12–22 万 tris 达标）；含书桌岛（苔石+木板+织毯）、歪斜书架+书+地球仪+提灯、巨幅摊开手稿+画架、花瓣罩落地灯、马克杯+蒸汽、书堆+卷轴、墨水瓶、信封火漆、散页、放大镜、蜡烛、原创橘猫学者（圆眼镜/青绿大衣/铁锈围巾/学者软帽/膝上小书）、漂浮羽毛笔 `QuillPivot`、学者猫 `CatHead`、松树、吊灯、藤蔓、蘑菇、踏脚石、树丛花与余烬光球/飘页；Blender EEVEE 48 spp 预览 `v4_round-04_study_blender.png` 自查 2 轮；旧 GLB 未动；`--import` exit 0、`verify_v4.ps1` PASS（data PASS / smoke 79）；代码提交 `b670b3b` |
| R05 | pending | Blender 油画五门镇 |
| R06 | pending | 档案馆 + 6 角色模型；导出 |
| R07 | pending | 场景接入 |
| R08 | pending | 新角色 + 实时肖像 |
| R09 | pending | 对话 HUD v4 |
| R10 | pending | RPG 规则与数据层 |
| R11 | pending | 线索热点与检定 |
| R12 | pending | 角色面板 + 旧存档迁移；导出 |
| R13 | pending | 写作台内心声音点评 |
| R14 | pending | 读帖联动线索 + 笔记 |
| R15 | pending | 思维阁 |
| R16 | pending | 案件簿 + 声望 + 等级奖励 |
| R17 | pending | 文具装备 + 商店 |
| R18 | pending | 徽章联动 + 调平；导出 |
| R19 | pending | 动效 + 画质弹窗 + 可读性 |
| R20 | pending | 五门镇氛围 |
| R21 | pending | 全流程回归 |
| R22 | pending | 修 bug + 性能 + 成品截图 |
| R23 | pending | 文档 + 最终导出 |
| R24 | pending | 最终验收冻结 |

## 每轮结束时必须写回

- `round`（本轮 N）、`status`、`next_round`、`next_task`、`carry_over`、`blockers`、`last_verified`、`last_green_commit`、`lock: none`；并把上表对应行改为 done（或 partial 并在 carry_over 写清剩余）。