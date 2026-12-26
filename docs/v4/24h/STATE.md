# STATE — Karma & Quill v4.0「油画五门镇」24 小时轮次状态

- project: `D:\KarmaQuill-godot`
- round: 10
- status: `ready_for_round_11`
- next_round: 11
- next_task: `R11 五门镇线索点与检定：CrpgWorld 增 15 个线索热点（每门 npc 对话检定 / spot 场景热点 / thread 读帖）；检定弹窗（2d6 骰子动画 + 成功/大成功/失败/大失败文案 + 补偿）；写入 rpg.clues / rpg.checks / XP；冒险手册显示线索 n/3；smoke 新测试（固定 rng 种子）PASS；e2e 点击热点 PASS；`v4_round-11_check.png``
- carry_over: []
- blockers: []
- last_verified: 2026-12-26 12:22 +08:00（R10：RPG 规则与数据层——新增 `data/rpg_rules.json`（4 属性 / 6 技能 / 5 档难度 / 2d6 白红检定与补偿 / XP 曲线 80+(lv-1)*40 / Lv2–Lv20 奖励表（每级 +1 技能点 +5 墨币 +1 灵感，Lv2 思维槽 2、Lv3 文具四槽全开、Lv4 思维槽 3 + 属性点、Lv5 画质提示）/ 思维与文具槽 / 声望 / 旧档迁移）；扩充 `data/rpg_content.json`（保留 R09 voices 6×7 + dialog 5×5×2，新增 15 线索=5 门×3（npc 对话/spot 热点/thread 读帖，14 白 1 红 hard）、8 思绪、12 文具=4 槽×3（30–120 墨币）、5 社区声望 + 5 档层级、15 项 + default 写作台短评池）；新增 `scripts/RpgSystem.gd`（default/ensure_rpg、xp_to_next/total_xp_to_level/level_for_xp/xp_progress、add_xp/claim_level_rewards/award_xp/xp_for_submission、spend_skill_point/spend_attr_point/reset_skills、collect_modifiers/collect_effects、compute_check_result/resolve_check、discover_clue/stage_clue_summary、thought 槽/解锁/装备、stationery 槽解锁/购买/装备/卸下、reputation、migrate_save 旧档一次性补发）；DataStore 载入 `rpg_rules.json` 并新增 rules/clues/thoughts/shop_items/reputation/commentary 访问器；`Game._default_save` 加 `save_version=4 + inspiration + rpg` 块，`_load_save()` 在 `_merge_dict` 前调用 `RpgSystem.migrate_save`（兼容旧档并避免重复补发）；`tools/verify_data_v4.py` 扩展校验 rpg_*.json；`--headless --import` exit 0；`verify_v4.ps1 -Full` PASS：data PASS（`rpg attrs=4 skills=6 clues=15 thoughts=8 items=12`）、smoke 213 PASS（新增 121 条 R10 断言，failures=0）、e2e 59 PASS；受保护 4 文件 SHA256 一致、旧 GLB mtime 仍为 2026-12-25）
- last_green_commit: `c6b9aaa`（R10 RPG 规则与数据层：`rpg_rules.json` + `rpg_content.json` 15 线索/8 思绪/12 文具 + `RpgSystem.gd` + 旧存档迁移；verify_v4.ps1 -Full PASS：data PASS / smoke 213 / e2e 59）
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
| R08 | done | 新角色 + 实时肖像：`CrpgWorld.gd` 从 `scholars_painted.glb` 按 `<key>_root`（writer/historian/mod/clerk/teacher/meme）摘取并归零 transform 实例化 6 角色（SCHOLAR_SCALE 0.98）替换占位玩家与 5 NPC，保留地面环/阴影/悬停/交互半径；因 painterly 糊 3D 小字改为 2D 名牌 `CrpgNameplateLayer`（深墨绿圆角牌 + 粗体姓名，按 locked/available/active/ready/claimed 着色、随相机投影逐帧定位）+ 网格菱形底牌与金色「!」（BoxMesh+SphereMesh，unshaded emission，状态变色/隐藏；Label3D `!` 在系统字体下不可见）；新增 `scripts/PortraitRig.gd`（`KQPortraitRig`：SubViewport 256×288 独立 3D 舞台，同一 GLB 角色 + accent 光环/三灯/书堆 + `painterly.gdshader` 后处理 + 待机呼吸；`actor_key_for_avatar` 映射旧头像名）；`Game.gd` 对话左栏懒创建/复用 132×146 实时肖像并标注「LIVE · 实时油画肖像」，重渲染前先摘除 rig 防释放，旧头像 PNG 保留；`tools/r08_shots.gd` 真实窗口拍 adventure/portrait/teacher + 6 张 256×288 rig 图，PIL 合成六肖像拼图 `v4_round-08_portraits.png`；`verify_v4.ps1 -Full` PASS（data PASS / smoke 79 / e2e 50）；受保护 4 文件与旧 GLB 未动；代码提交 `60fc5db` |
| R09 | done | 对话 HUD v4（左肖像 + 右内心声音）：`Game.gd` 对话框改响应式三栏（全宽左右 64、top -548/bottom -100，1440×860 时 1312×448；1180×700 可读）：左 `KQPortraitFrame`（296×420，name / status pill 可接委托·进行中·可领奖励·已完成·未解锁 / subtitle「LIVE · 实时油画肖像」）承载 R08 `KQPortraitRig`（内缩 10/22/10/4，实拍 252×294 不裁帽）；中栏 stage pill + title +「ESC 离开」+ 原台词 + 全部原选项；右 `KQVoiceColumn`（264×420，6 声音各 44px 行，高亮 1–2 个）；frame/voice column 跨重渲染保留（先摘除再 clear）并设 `v4_skip_subtree` 防 `_v4_reskin` 改坏纸面样式；新增 `data/rpg_content.json`（meta + voices 6 声音各 7 句 + dialog 5 NPC × 5 状态 × 2 句 = 50 句）与 `DataStore.rpg_voices()/rpg_voice()/rpg_dialog_voices()`；`CrpgWorld.set_nameplates_visible()`（`nameplates_enabled`）对话时隐藏 2D 名牌、关闭恢复；`tools/r09_shots.gd` 拍 4 张截图；smoke +13（92 PASS）、e2e +9（59 PASS）；`verify_v4.ps1 -Full` PASS；受保护 4 文件与旧 GLB 未动；代码提交 `9e16501` |
| R10 | done | RPG 规则与数据层：`data/rpg_rules.json`（4 属性/6 技能/5 难度/2d6 白红检定/XP 曲线/Lv2–Lv20 奖励表/思维与文具槽/声望/迁移）；`data/rpg_content.json` 扩充 15 线索（5 门×npc/spot/thread）、8 思绪、12 文具（4 槽×3，30–120 墨币）、5 社区声望 + 评级、commentary 短评池（保留 R09 voices 6×7 + dialog 5×5×2）；新增 `scripts/RpgSystem.gd`（XP/升级奖励/技能点与属性点/上限与重置/修正汇总/2d6 检定/线索/思维阁/商店装备/声望/旧档迁移）；`DataStore` 载入 + 访问器；`Game._default_save` 带 `save_version=4 + inspiration + rpg`，`_load_save()` 先迁移再合并默认；`verify_data_v4.py` 校验 rpg_*.json；smoke +121（213 PASS）、e2e 59 PASS、`verify_v4.ps1 -Full` PASS；纯数据轮无新界面无截图；代码提交 `c6b9aaa` |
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