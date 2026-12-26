# STATE — Karma & Quill v4.0「油画五门镇」24 小时轮次状态

- project: `D:\KarmaQuill-godot`
- round: 7
- status: `ready_for_round_8`
- next_round: 8
- next_task: `R08 新角色 + 实时肖像：CrpgWorld 实例化 scholars_painted.glb 6 角色替换占位玩家/学者猫（节点实际为 writer_root / historian_root / mod_root / clerk_root / teacher_root / meme_root，各带 <key>_head / <key>_portrait_anchor / <key>_prop；不是 scholar_*_root；保留 hover/名牌/头顶标记/交互半径；可顺带放大角色）；PortraitRig.gd：SubViewport 渲染同一角色 + 油画滤镜作对话头像，旧头像 PNG 保留给人设弹窗/小地图；e2e 适配；v4_round-08_portrait.png；verify_v4.ps1 -Full PASS`
- carry_over: []
- blockers: []
- last_verified: 2026-12-26 08:25 +08:00（R07：默认 painted 场景接入完成（study_island_painted / five_gates_town / archive_hall），`set_backdrop("classic")` 懒加载旧 3 GLB 回退正常；`--import` exit 0 无错；`verify_v4.ps1 -Full` PASS：data PASS（game_data sha=ee5b0fdf2579 / real=20274 / crpg npcs=5 pickups=5）、smoke 79 PASS、e2e 50 PASS failures=0；8 张 `v4_round-07_*` 重拍并 Read 自查通过（adventure 无 tooltip 遮挡）；受保护 4 文件 SHA256 一致、旧 GLB mtime 仍为 2026-12-25）
- last_green_commit: `88eb76e`（R07 painted 场景接入 + CrpgWorld 适配 + e2e 适配；verify_v4.ps1 -Full PASS）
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
| R06 | done | 潮汐档案馆 + 6 学者猫模型；导出 build：`tools/blender_archive_painted.py` → `assets/models/archive_hall.glb`（187,639 tris / 303,536 verts / 808 meshes / 53 mats / 29.76 MB，12–24 万 tris 且 ≤100MB 达标；sha 前16 `7A6206D17C94A441`；uid `uid://nbofy7q8a2bk`；含石板广场/石厅+玫瑰窗/绿铜肋穹顶/双塔/读书回廊/阅览附楼/巨型书架/巨书堆/卡片柜/讲台/潮池/6 松树/6.87 万草叶，预览自查 2 轮定稿）；`tools/blender_scholars_painted.py` → `assets/models/scholars_painted.glb`（70,012 tris / 36,612 verts / 810 meshes / 48 mats / 16.03 MB，≤12 万 tris / ≤40MB；6 角色各 11,440–11,988 tris：`writer_root` + `scholar_historian_root` / `scholar_mod_root` / `scholar_clerk_root` / `scholar_teacher_root` / `scholar_meme_root`，各带 `_head` / `_portrait_anchor` / `_prop` 及 book/gavel/quill/blocks/controller/journal；sha 前16 `D3BFE97D4568DDE4`；uid `uid://dl4ia1qatfbhd`；预览自查 3 轮定稿）；合成 `docs/screenshots/v4_round-06_models.png`（1440×1728，sha 前16 `9D4462286E67C3E6`）；`--import` exit 0 无错；`verify_v4.ps1` PASS（data PASS / smoke 79 / e2e skipped）；导出 `build/KarmaQuill.exe` 104,591,872 B + `build/KarmaQuill.pck` 1,073,118,148 B（含 4 个 painted GLB 与 `crpg_data.json`）；临时目录 `exetest_r06` 实跑 `--screen=home --quit-after 120` exit 0、`--screen=adventure --quit-after 180` exit 0；受保护文件与旧 GLB 未动；代码/GLB 提交 `546f279` |
| R07 | done | 场景接入：`Scene3D.gd` 重写（默认 `backdrop="painted"` 只加载 `study_island_painted.glb` / `five_gates_town.glb` / `archive_hall.glb`；mode `town`/`crpg`→town、`campaign`/`study`/`archive`；墨绿黄昏 `SKY_PAINTED`、8 盏暖色路灯、town/archive 流萤/暖尘；`set_backdrop("classic")` 懒加载旧 3 GLB 并保留旧动画，实测 visible_portal=true）；`CrpgWorld.gd` 适配（plaza_y=0.130 / ground_y=0.045 双平面拾取、24 个圆/盒 blockers 推挤滑动、NPC/拾取新坐标）；`data/crpg_data.json` 五门镇坐标/障碍/文案（5 NPC / 5 书页不变）；`Game.gd` adventure/campaign 用 town、`CRPG_PORTAL_POS` 五门点、minimap walk_radius、首页/地图/档案室文案；`tools/e2e_crpg.gd` 新地面高度/点位/首页卡片断言；`tools/r07_shots.gd` 8 张真实窗口截图；`verify_v4.ps1 -Full` PASS（data PASS / smoke 79 / e2e 50）；受保护 4 文件与旧 GLB 未动；代码提交 `88eb76e` |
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