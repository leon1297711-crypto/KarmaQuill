# STATE — Karma & Quill v4.0「油画五门镇」24 小时轮次状态

- project: `D:\KarmaQuill-godot`
- round: 5
- status: `ready_for_round_6`
- next_round: 6
- next_task: `R06 档案馆 + 6 角色模型；导出：tools/blender_archive_painted.py → archive_hall.glb（12–24 万 tris / ≤100MB）、tools/blender_scholars_painted.py → scholars_painted.glb（橘猫写手 + 5 位学者猫带道具，合计 ≤12 万 tris / ≤40MB）；预览 v4_round-06_models.png；verify PASS；导出 build 并临时目录实跑 --screen=home --quit-after 120 exit 0`
- carry_over: []
- blockers: []
- last_verified: 2026-12-26 06:34 +08:00（R05：Blender 生成 `five_gates_town.glb` 319,110 tris / 47.81 MB；`godot --headless --import` exit 0（54.4 s）无错；`verify_v4.ps1` PASS：data PASS / smoke 79 PASS / e2e skipped；预览图自查 3 轮定稿）
- last_green_commit: `0b121b3`（R05 Blender 油画五门镇：`blender_town_painted.py` + `five_gates_town.glb`；verify PASS）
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
| R05 | done | Blender 油画五门镇：`tools/blender_town_painted.py` → `assets/models/five_gates_town.glb`（319,110 tris / 374,262 verts / 1,931 meshes / 2,041 selected nodes / 57 mats / 47.81 MB，≤140MB 且 20–40 万 tris 达标）；含悬浮海港岛地形+崖壁悬岩+草地、石板广场+罗盘马赛克+五向路标灯柱+6 盏煤气灯+书报亭推车+公告栏+长椅花箱水洼；5 座原创地标（AskHistorians 钟楼档案塔鸽舍、NeutralPolitics 议事厅讲台双旗、AmITheAsshole 法院门廊天平浮雕证人席、ExplainLikeImFive 学堂钟架黑板架巨型铅笔+背面朝外黑板、HistoryMemes 旧戏院海报墙双面具招牌+退场面具屋顶招牌）、6 栋歪木屋+海港小棚、6 条石板路、松树灌木花丛草叶（补 3 万草叶至 25.5 万 tris 底模）、码头吊机电台浮标小船水面雾灯、漂浮光球纸页；`painted_tex/tw_*` 55 张新贴图；EEVEE 48 spp 预览 `v4_round-05_town_blender.png`（1440×860，1,716,863 B，sha 前16 `5B742972BC01BBCB`，自查 3 轮：1 相机过近边缘裁切→2 后拉全岛但背景板露底边且画面偏暗→3 补大背景板/柔光/压暗锈红屋顶/缩灯罩/后移小木屋 + 给学堂与旧戏院加朝外背面招牌定稿）；旧 GLB 未动；`--import` exit 0；`verify_v4.ps1` PASS（data PASS / smoke 79） |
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