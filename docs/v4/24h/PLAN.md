# v4.0「油画五门镇」24 小时开发计划（PLAN）

- 工程：`D:\KarmaQuill-godot`（Godot 4.8 + Blender 5.3.1）
- 美术/玩法规范：`docs/v4/ART_BIBLE.md`、`docs/v4/GAME_DESIGN.md`
- 数据基线：`docs/v4/24h/data_baseline.json`（不可变文件哈希 + 数量）
- 每轮验证：`pwsh -NoProfile -File D:\KarmaQuill-godot\tools\verify_v4.ps1`（含数据完整性 + smoke）；涉 UI/交互的轮次跑 `-Full`（追加 e2e）
- 每轮最多 45 分钟；做不完就把剩余子任务写回 STATE.md 的 `carry_over`，下一轮先补
- 每轮截图命名：`docs/screenshots/v4_round-NN_<name>.png`（成品统一 `v4_final_*.png`）
- 标记：**P0** = 必须完成；P1 = 有余力再做

## R0 准备轮（已完成，不在定时任务里）

- 备份 v3.1 到 `backup/v3.1_before_v4/`（build 可执行 + 项目源码/数据/文档）
- 数据基线 `docs/v4/24h/data_baseline.json` + `tools/verify_data_v4.py` + `tools/verify_v4.ps1`
- 基线验证：data PASS / smoke 79 PASS / e2e 50 PASS
- 文档：ART_BIBLE / GAME_DESIGN / PLAN / MASTER_PROMPT / STATE / LOG
- git 基线提交与 tag

## 24 轮任务表

| 轮次 | 目标 | 主要产出 | 验收 |
| --- | --- | --- | --- |
| R01 P0 ✅ done 2026-12-26 | 油画后处理基础 | `shaders/painterly.gdshader`、`scripts/Painterly.gd`；`Scene3D` 增加 `set_painterly_params/get_painterly_params`；只作用 3D 场景层，不糊 UI；低画质自动关 | verify PASS；截图 `v4_round-01_launch.png`、`v4_round-01_adventure.png`；记录开关对比 |
| R02 P0 ✅ done 2026-12-26 | UI 主题与组件库 v4 | `tools/gen_ui_art_v4.py` → `assets/ui_v4/`（旧纸九宫格、墨线、按钮、印章、暗角）；新建/扩展 `UiKitV4.gd`（颜色、PaperPanel、InkButton、InkTabs、XPBar、SkillRow、PortraitFrame、VoiceColumn、DieRoll）；旧 UiKit API 保持兼容 | verify PASS；`v4_round-02_components.png`；不破坏旧调用 |
| R03 P0 ✅ done 2026-12-26 | 全页面换皮（不删功能） | Game.gd 切到 v4 主题：顶栏、启动页、启动台、闯关、冒险 HUD、档案室、原帖库、写作台、弹窗；全部旧入口/按钮保留 | `verify_v4.ps1 -Full` PASS（data PASS / smoke 79 / e2e 50）；截图 `v4_round-03_{launch,home,campaign,studio,archive,real,adventure,settings}.png`；代码提交 `92fbc25` |
| R04 P0 ✅ done 2026-12-26 | Blender 油画书桌岛 | `tools/blender_painted_common.py`（笔触贴图/三阶色/导出工具）+ `tools/blender_study_painted.py` → `assets/models/study_island_painted.glb`；Blender 预览渲染；不覆盖旧 GLB | GLB 存在且 ≤90MB（实际 **157,015 tris / 27.14 MB**，1,016 meshes / 46 mats）；`godot --headless --import` 无错（exit 0）；`v4_round-04_study_blender.png`（1440×860，EEVEE 48 spp，自查 2 轮通过）；`verify_v4.ps1` PASS（data PASS / smoke 79）；commit `b670b3b` |
| R05 P0 ✅ done 2026-12-26 | Blender 油画五门镇 | `tools/blender_town_painted.py` → `assets/models/five_gates_town.glb`：半径 8 石板广场、5 门地标（钟楼/议事厅/法院/学堂/旧戏院）、歪屋、煤气灯、码头、书堆；预览渲染 | GLB 存在且预算达标（实际 **319,110 tris / 47.81 MB**，1,931 meshes / 2,041 nodes / 57 mats）；`godot --headless --import` exit 0 无错（54.4 s，uid `uid://cf03hb0mxvfk1`）；`v4_round-05_town_blender.png`（1440×860，EEVEE 48 spp，自查 3 轮定稿）；`verify_v4.ps1` PASS（data PASS / smoke 79）；旧 GLB 与数据文件未动 |
| R06 P0 ✅ done 2026-12-26 | Blender 潮汐档案馆 + 6 学者猫；导出 build | `tools/blender_archive_painted.py` → `assets/models/archive_hall.glb`；`tools/blender_scholars_painted.py` → `assets/models/scholars_painted.glb`（橘猫写手 `writer_root` + 5 位学者猫 `scholar_*_root`，各带道具与 `_head` / `_portrait_anchor`）；合成 `v4_round-06_models.png`；导出 build 并临时目录实跑 | 两 GLB 达标（archive **187,639 tris / 29.76 MB**，uid `uid://nbofy7q8a2bk`；scholars **70,012 tris / 16.03 MB**，6 角色各 11,440–11,988 tris，uid `uid://dl4ia1qatfbhd`）；`--import` exit 0 无错；`v4_round-06_models.png`（1440×1728，archive 2 轮 / scholars 3 轮自查定稿）；`verify_v4.ps1` PASS（data PASS / smoke 79）；导出 `build/KarmaQuill.exe` 104,591,872 B + `KarmaQuill.pck` 1,073,118,148 B（PCK 含 4 个 painted GLB 与 `crpg_data.json`），临时目录 `--screen=home --quit-after 120` exit 0（adventure 180 亦 exit 0）；受保护文件与旧 GLB 未动；代码/GLB 提交 `546f279` |
| R07 P0 ✅ done 2026-12-26 | 场景接入：五门镇/书桌岛/档案馆 | Scene3D 新增 `town` 模式及 painted study/archive；adventure 用五门镇（等距相机），旧模式保留可回退；CrpgWorld 适配新地面/行走半径/NPC 坐标/热点 | 完成：`Scene3D.gd` 重写（默认 `backdrop="painted"` 加载 study_island_painted / five_gates_town / archive_hall；town + campaign + study/archive 模式、墨绿黄昏天空、8 盏暖灯与 town/archive 粒子；`set_backdrop("classic")` 懒加载旧 3 GLB 并保留旧动画，实测 `visible_portal=true`）；`CrpgWorld.gd` 双平面（plaza_y 0.130 / ground_y 0.045）+ 24 个圆/盒 blockers 推挤滑动 + NPC/拾取新坐标；`data/crpg_data.json`、`Game.gd`、`tools/e2e_crpg.gd` 适配；`--import` exit 0；`verify_v4.ps1 -Full` PASS（data PASS / smoke 79 / e2e 50）；8 张 `v4_round-07_*` 重拍并 Read 自查通过（`adventure.png` 无 tooltip 遮挡）；受保护 4 文件与旧 GLB 未动；代码提交 `88eb76e` |
| R08 P0 ✅ done 2026-12-26 | 新角色 + 实时肖像 | CrpgWorld 实例化 `scholars_painted.glb` 的 6 个角色（保留 hover/名牌/头顶标记/交互半径）；`PortraitRig.gd`：SubViewport 渲染同一角色 + 油画滤镜作对话头像；旧头像 PNG 保留给人设弹窗/小地图 | 完成：`CrpgWorld.gd` 从 `scholars_painted.glb` 实际节点 `writer_root`/`historian_root`/`mod_root`/`clerk_root`/`teacher_root`/`meme_root` 摘取并归零 transform 实例化 6 角色（scale 0.98）替换占位玩家与 5 NPC，保留地面环/阴影/hover/交互半径；新增 2D 名牌 `CrpgNameplateLayer`（painterly 下清晰）与网格菱形底牌 + 金色「!」标记（状态变色/隐藏）；新增 `scripts/PortraitRig.gd`（`KQPortraitRig`，SubViewport 256×288 独立 3D 舞台 + 同角色 + `painterly.gdshader` 后处理 + 待机呼吸，`actor_key_for_avatar` 映射）并嵌入 `Game.gd` 对话左栏 132×146（「LIVE · 实时油画肖像」，重渲染前摘除防释放，旧头像 PNG 保留）；`tools/r08_shots.gd` 拍 `v4_round-08_adventure.png` / `v4_round-08_portrait.png` / `v4_round-08_portrait_teacher.png` + 6 张 `v4_round-08_rig_<key>.png`，PIL 合成 `v4_round-08_portraits.png`；`--import` exit 0；`verify_v4.ps1 -Full` PASS（data PASS / smoke 79 / e2e 50）；受保护 4 文件与旧 GLB 未动；代码提交 `60fc5db` |
| R09 P0 ✅ done 2026-12-26 | 对话 HUD v4（左肖像 + 右内心声音） | 对话面板重排：左 PortraitFrame、中台词/选项、右 6 声音竖列（数据读 `rpg_content.json` 的 voices）；保留全部原选项/状态/奖励逻辑、Esc 关闭、不穿透 | 完成：`scripts/Game.gd` 对话面板改响应式三栏（anchor 0..1 / 左右 64 / top -548 / bottom -100；1440×860 为 1312×448，1180×700 缩放实测可读）：左 `KQPortraitFrame`（296×420，状态 pill 五态 + 「LIVE · 实时油画肖像」）承载 R08 `KQPortraitRig`（内缩 10/22/10/4，252×294）；中栏 stage pill/title/ESC 离开/原文台词/全部原选项；右 `KQVoiceColumn`（264×420，6 声音各 44px 行，1–2 个高亮状态专属台词）；frame/voice column 跨重渲染保留并 `v4_skip_subtree`；新增 `data/rpg_content.json`（voices 6×7 句 + dialog 5 NPC×5 状态×2 句=50 句）与 `DataStore.rpg_voices/rpg_voice/rpg_dialog_voices`；`CrpgWorld.set_nameplates_visible()` 对话隐藏名牌/关闭恢复；`tools/r09_shots.gd` 拍 `v4_round-09_dialogue.png` / `_ready.png` / `_locked.png` / `_1180.png`；smoke 92 PASS / e2e 59 PASS / `verify_v4.ps1 -Full` PASS；受保护 4 文件与旧 GLB 未动；代码提交 `9e16501` |
| R10 P0 ✅ done 2026-12-26 | RPG 规则与数据层 | `data/rpg_rules.json`（4 属性/6 技能/难度/XP 曲线/等级奖励/槽位）、`data/rpg_content.json`（6 声音台词池、15 线索、8 思绪、12 文具）；`scripts/RpgSystem.gd`（XP/升级/2d6 检定/修正汇总/线索/思维/装备/存档迁移）；DataStore 载入 | 完成：`data/rpg_rules.json`（version `4.0-r10`：4 属性 intellect/psyche/expression/composure；6 技能 evidence/logic/rhetoric/empathy/oratory/composure 初始 2 上限 6、属性>1 提到 7；5 档难度 6/8/10/12/14；2d6 + 技能 + 属性修正 + 装备/思维修正；白检定 10 XP 可重试 / 红检定 20 XP 一案一次；XP 曲线 80+(lv-1)*40、Lv2–Lv20 奖励表每级 +1 技能点 +5 墨币 +1 灵感，Lv2 思维槽 2 / Lv3 文具四槽全开 / Lv4 思维槽 3 + 属性点 / Lv5 画质提示；思维阁 1/2/3 槽；文具 nib/ink/paper/lamp 解锁 1/2/3 级；声望 0–100；legacy_levels 迁移），`data/rpg_content.json` 扩充（保留 R09 voices 6×7 + dialog 5×5×2；新增 clues 15 = 5 门 × npc/spot/thread，14 白 1 红 hard；thoughts 8；shop_items 12 = 4 槽×3 价格 30–120；reputation 5 + tiers 5；commentary 15+default），`scripts/RpgSystem.gd`（962 行：default_rpg / ensure_rpg / xp_to_next / total_xp_to_level / level_for_xp / xp_progress / add_xp / claim_level_rewards / award_xp / xp_for_submission / spend_skill_point / spend_attr_point / reset_skills / collect_modifiers / collect_effects / compute_check_result / resolve_check / discover_clue / stage_clue_summary / thought 槽与装备 / shop 购买与装备 / reputation / migrate_save 幂等迁移），`DataStore.gd` 载入 `rpg_rules` + 12 个访问器，`Game.gd` `_default_save` 含 save_version 4 + inspiration + rpg、`_load_save(path_override)` 先迁移再 `_merge_dict`，`verify_data_v4.py` 校验 rpg_*.json；smoke +121 断言（213 PASS failures=0）、e2e 59 PASS、`verify_v4.ps1 -Full` PASS（data PASS / smoke 213 / e2e 59，日志 `r10_verify1.log`）；纯数据/逻辑轮无新界面无截图  |
| R11 P0 ✅ done 2026-12-26 | 五门镇线索点与检定 | CrpgWorld 增 15 个线索热点（每门 npc 对话检定 / spot 场景热点 / thread 读帖）；检定弹窗（2d6 骰子动画 + 成功/大成功/失败/大失败文案 + 补偿）；写入 rpg.clues / rpg.checks / XP；冒险手册显示线索 n/3 | 完成：`data/crpg_data.json` 增 `world.hotspots` 10 条可行走坐标（5 spot + 5 thread；5 npc 逻辑热点由 CrpgWorld 按 NPC 坐标生成）；`scripts/CrpgWorld.gd` 增 `hotspot_reached` 信号、15 热点（spot = 矮石碑+摊开旧档案+墨线+金蜡封+悬浮晶石+光晕环+OmniLight；thread = 木柱读帖架+旧纸告示板+横梁+3 墨线+红蜡封+晶石），状态色 available 舞台色 / failed 锈橙 / found·resolved 绿 / locked 灰，晶石浮动旋转、悬停命中 tooltip、点击寻路 `walk_to_hotspot` / `warp_to_hotspot` / `get_world_hotspots` / `get_hotspot_xz`；`scripts/Game.gd` 检定弹窗（旧纸面板 760 宽 + KQDieRoll 2d6 骰子动画 + 技能/属性/修正/难度公式 + 成功/大成功！/失败/大失败文案 + 双 6 灵感+1 声望+3 / 双 1 灵感+1 / 白失败可重试 / 红失败一案一次 + 线索卡低语 + ESC 暂离）；对话 NPC 检定选项（检定 · 标题 / ✓ 线索已收录 / ✕ 红检定已用尽）；写入 rpg.clues / rpg.checks / XP 并同步冒险手册「线索 n/15 · 书页 n/5」+ 每门「线索 n/3」；smoke +69（总 282 PASS failures=0，含固定 rng 种子 20261226 复现骰子 [5,3]）；e2e +13（72 PASS failures=0，真实悬停+点击 thread 热点→弹窗→真实点击掷骰→0.85s 落定→收下线索关闭）；`verify_v4.ps1 -Full` PASS（data PASS / smoke 282 / e2e 72）；4 张 1440×860 截图 `v4_round-11_{hotspots,ready,check,fail}.png` Read 自查通过（弹窗 760×405/570/421 均居中不溢出）；受保护 4 文件与旧 GLB 未动；代码提交 `6df348f` |
| R12 P0 | 角色面板 + 旧存档迁移；R12 导出 | 角色面板（4 属性、6 技能、技能点/属性点分配、XP 条、声望）；`_migrate_save_v4()` 读旧存档补 rpg 块并按等级补技能点；用 `backup/v3.1_before_v4/build/KarmaQuill_save.json` 副本做迁移测试（不得写 build 真存档）；导出+临时目录实跑 | 迁移测试 PASS（旧字段全在、save_version=4）；verify -Full PASS；导出 exit 0；`v4_round-12_character.png` |
| R13 P0 | 写作台内心声音点评 | 写作台新增「内心声音」点评区：按 Grader 检查项 + 已获线索实时给 2–4 条短评（缺年代→考据、结构/连接→逻辑、重复词→修辞、字数/回应→共情、段落→辩才、语气→淡定）；不修改评分算法；保留 RUBRIC/模板/字数/Submit | `verify_v4.ps1 -Full` PASS；截图 studio（round-13） |
| R14 P0 | 读帖联动线索 + 档案室线索笔记 | 首次在写作台/档案室打开某题原帖 → 解锁该门 thread 线索（+8 XP 一次）；档案室笔记本显示每关线索 n/3 与文本；真实原帖库保持纯阅读不动 | smoke 新测试 PASS；data 校验 PASS；`v4_round-14_notebook.png` |
| R15 P0 | 思维阁 | 思维阁弹窗/面板：8 条思绪（未解锁显示条件）、槽位 1/2/3（按等级解锁）、装备/卸下；RpgSystem 应用所有思绪修正（检定/奖励/提示） | smoke 新测试 PASS；`v4_round-15_thoughts.png` |
| R16 P0 | 案件簿 + 声望 + 等级奖励 | 冒险手册升级为案件簿（5 门×4 题：已读、线索 n/3、最佳分、状态：未读/进行中/可领奖/已领/已掌握）；5 社区声望条；`_grant_level_rewards()` 升级发技能点/墨币/灵感/解锁槽；XP 源全接入 | smoke 新测试 PASS；e2e 领奖→升级 PASS；`v4_round-16_casebook.png` |
| R17 P0 | 文具装备 + 商店 | 4 槽文具（笔/墨/纸/灯）面板 + 书报亭商店（墨币购买/装备）；RpgSystem 计算修正（检定、墨币%、XP%、热点半径）；存档字段 | smoke 新测试 PASS；`v4_round-17_shop.png` |
| R18 P0 | 徽章联动 + 数值调平；R18 导出 | 首次获得徽章 +25 XP；徽章墙 v4 化；脚本模拟 20 题进度检查 XP 曲线与升级节奏并调 `rpg_rules.json`；导出+临时目录实跑 | 模拟脚本输出记录进 LOG；verify -Full PASS；临时目录 exit 0；`v4_round-18_badges.png` |
| R19 P0 | 动效 + 画质弹窗 + 可读性 | 纸页/面板动效（120–220ms）、切屏过渡；画质弹窗加 `油画滤镜 / 笔触强度 / 颗粒 / 暗角` 并与档位联动；1180×700 与 1440×860 可读性检查 | verify PASS；两尺寸截图；`v4_round-19_settings.png` |
| R20 P1 | 五门镇氛围 | town 场景雨丝、雾、灯闪、湿地面反射；NPC 头顶标记与 hover tooltip v4；可用 `assets/audio` 现有音效做环境/点击音（低档关闭粒子） | verify -Full PASS；`v4_round-20_atmosphere.png` |
| R21 P0 | 全流程回归 | smoke 扩到 ≥120 项；e2e 覆盖对话/热点/角色面板/思维阁/商店/领奖/设置；跑 `verify_v4.ps1 -Full`；数据校验；11 张截图初检 | smoke ≥120 全过、e2e 全过、data PASS；截图问题清单写入 LOG |
| R22 P0 | 修 bug + 性能 + 成品截图 | 修完 P0 bug；检查 1440×860 帧率与加载；生成 `docs/screenshots/v4_final_*.png`（12 张：launch/home/campaign/adventure/check/dialogue/studio/result/archive/notebook/character/settings） | verify -Full PASS；截图逐张自查通过 |
| R23 P0 | 文档 + 最终导出 | 更新 README.md（v4.0）、build/使用说明-Godot版.txt、`docs/v4/CHANGES.md`（改动文件清单）；`--import` + export-release；拷 exe+pck 到 `D:\Downloads\tmp\exetest_v4` 跑 `--screen=adventure --quit-after 300` 与 `--screen=studio --quit-after 180`；校验 PCK 含 rpg 数据与新 GLB；确认 `build/KarmaQuill_save.json` 未动 | 导出 exit 0；PCK 核对记录；文档齐全 |
| R24 P0 | 最终验收冻结 | 只修 P0；写 `docs/v4/REPORT.md`（目标、完成度、改动文件、测试、截图、已知问题）；确认 12 张成品截图；STATE 置 round=24 / status=frozen；不再开新功能 | 最终 verify PASS；REPORT/截图齐全；本文件与 STATE 勾选完毕 |

## 每轮固定动作

1. 读 `STATE.md` → 本文件对应行 → `LOG.md` 末 30 行 → 相关 `ART_BIBLE` / `GAME_DESIGN` 章节。
2. 做本轮任务（≤45 分钟），只改本轮相关文件；不删旧文件、不删旧数据。
3. 改资源后先 `godot --headless --path D:\KarmaQuill-godot --import`；跑 `verify_v4.ps1`（UI 轮次 `-Full`）。
4. 有画面改动就截图并 Read 图片自查（按 ART_BIBLE 第 7 节），最多返工 2 次。
5. 更新 STATE.md、LOG.md、本文件勾选状态；git commit（若可用）。
6. 第 24 轮后不再开发。

## 风险与回退

- 任何一轮把工程弄坏：`git reset --hard` 到 `STATE.last_green_commit`（若该轮未提交），或从 `backup/v3.1_before_v4/project/` 恢复对应文件；旧 GLB 不覆盖，新 GLB 独立命名。
- 旧存档 `build/KarmaQuill_save.json`：只读；测试只用副本；迁移测试路径 `D:\Downloads\tmp\v4_migrate_test\KarmaQuill_save.json`。
- 数据基线失败：立即停手，把失败项写入 STATE.blockers，不覆盖任何 data 文件。
- 渲染/GPU 被占用导致截图失败：重试 1 次，仍失败则记 blocker 并继续不依赖画面的任务。