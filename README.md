# Karma & Quill — Godot 4 高清 3D CRPG 版（v3.1 CRPG · Ink & Ember）

Electron + Three.js 原版的 Godot 4 独立重写版。全部工程、工具、缓存、导出物都在 **D 盘**，C 盘原版只读、未改动。
v3.0 把 3D 场景与 UI 整体重做为 Forward+ / 2K PBR / Blender 高模 GLB / Ink & Ember 主题；
**v3.1** 在此基础上修好顶栏与整卡点击，并把「冒险」做成可玩的 **3D CRPG 五门广场**（左键点地移动、点学者猫 NPC 对话接委托、拾取书页得奖励），新增游戏内画质设置、CRPG HUD / 对话 / 冒险手册 / 小地图。

## 快速运行

- 可执行文件：`D:\KarmaQuill-godot\build\KarmaQuill.exe`（需与同目录 `KarmaQuill.pck` 一起使用）
- 使用说明：`D:\KarmaQuill-godot\build\使用说明-Godot版.txt`（v3.1 已更新）
- 实机截图：`D:\KarmaQuill-godot\docs\screenshots\v5_final_*.png`（15 张，1440×860；`v4_final_*.png` 为 v3.0 旧版）
- 包体（v3.1 重新导出）：`KarmaQuill.exe` 104,591,872 B（约 104.6 MB）+ `KarmaQuill.pck` 955,960,396 B（约 955.96 MB），合计 1,060,552,268 B ≈ **1.06 GB**

## 安装位置

| 内容 | 路径 |
| --- | --- |
| Godot 4.8-stable 便携版 | `D:\Tools\Godot\`（`Godot_v4.8-stable_win64.exe` / `..._console.exe`，空文件 `._sc_` 自包含） |
| Godot 导出模板 | `D:\Tools\Godot\editor_data\export_templates\4.8.stable\` |
| Blender 5.3.1 便携版 | `D:\Tools\Blender\blender-5.3.1-windows-x64\blender.exe` |
| 下载的压缩包 | `D:\Downloads\Godot_v4.8-stable_win64.exe.zip`、`blender-5.3.1-windows-x64.zip`、`Godot_v4.8-stable_export_templates.tpz` |
| 工程 | `D:\KarmaQuill-godot\` |
| 临时目录 | `D:\Downloads\tmp`（运行时 `TEMP/TMP` 与 `APPDATA` 均指向 D 盘） |

验证：`Godot_v4.8-stable_win64_console.exe --headless --version` → `4.8.stable.official.6b1d9928d`；`blender.exe --version` → `5.3.1`。

## v3.1 改动了哪些文件（相对 v3.0）

### 新增
- **`data/crpg_data.json`**（9,644 B）：五门广场配置——5 位学者猫 NPC（id / 对应关卡 / 名字 / 头衔 / 坐标 / 主题色 / 道具 / 5 种状态问候 / 写作技巧）、5 张遗失书页、4 步 CRPG 教程、奖励数值（初识 +1/+2/+5，委托 +15/+8/+25，书页 +2/+3/+4）、HUD 文案；同时被 `scripts/DataStore.gd` 在构建时载入。
- **`scripts/CrpgWorld.gd`**：3D 五门广场世界（挂在 `scenes/Main.tscn`）。橘猫学者玩家、5 位学者猫 NPC（石座 / 金环 / 发光环 / 长袍 / 猫头 / 特色帽与道具 `book·gavel·quill·blocks·controller` / 名牌 / 头顶 `!` `✓` 标记）、5 张金色卷轴书页、点地移动（`walk_to` / `walk_to_npc` / `warp_to` / `warp_to_npc` / `stop` / `set_new_target`）、自动走近 NPC 弹对话、拾取、落点标记、屏幕半径拾取、软 hover 高亮与 tooltip、`_input` 跟踪鼠标位置；信号 `npc_interact_requested / pickup_reached / ground_clicked / hover_changed / hover_cleared`。
- **`scripts/CrpgMinimap.gd`**：右下角圆形小地图（玩家、NPC 菱形、书页金点；点地移动 / 点菱形走向 NPC）。
- **`scripts/FiligreeFrame.gd`**：金色花边装饰框 `KQFiligree`（`_ready` 强制 `mouse_filter=IGNORE`，不挡点击）。
- **`tools/e2e_crpg.gd`**：真实窗口 + 真实鼠标事件端到端测试（`root.push_input`），覆盖 hover tooltip、点地移动、自动走近 NPC 对话、对话面板不穿透、接委托、提交、回广场领赏、领奖、小地图、拾取、设置弹窗、顶栏与首页整卡点击。
- **`docs/screenshots/v5_final_*.png`**（15 张，1440×860）：
  `01_launch` 启动页、`02_home` 启动台、`03_adventure` 五门广场、`04_adventure_move` 点地移动、`05_dialogue_ready` 可领奖对话、`06_dialogue_reward` 初识奖励横幅、`07_pickup` 书页拾取奖励、`08_settings` 画面与画质设置、`09_tutorial` CRPG 冒险指南、`10_campaign` 闯关页、`11_studio` 写作台、`12_result` 评分结果（含「回五门广场找导师领赏 →」）、`13_archive` 档案室、`14_real` 真实原帖库、`15_real_post` 原帖阅读弹窗。

### 修改
- **`scenes/Main.tscn`**：新增 `CrpgWorld` 节点（3D 广场，挂 `CrpgWorld.gd`）。
- **`scripts/Game.gd`**（现约 3,200+ 行）：
  - 点击修复：`_build_campaign / _build_archive / _build_real / _build_studio` 的全屏 `MarginContainer` 设 `mouse_filter = MOUSE_FILTER_IGNORE`（此前它盖住顶栏导致启动台/档案室上面的导航点不到）；新增 `_panel_click(panel, cb)` 并套到 `_feature_card`、`_post_list_card`、`_real_card` 及首页 `banner`，卡片内部容器改 IGNORE，整张卡任意空白处都能点。
  - 顶栏：导航改为 `冒险 / 启动台 / 闯关 / 档案室 / 原帖库`，工具按钮 `?`（教程）与 `画质`（设置弹窗）；`show_screen("adventure")` 路由。
  - CRPG 玩法：`_crpg_*`（`_build_adventure / _crpg_open_dialogue / _crpg_render_dialogue / _crpg_claim_quest / _crpg_apply_rewards / _crpg_show_reward / _crpg_refresh_all / _crpg_track_click / _go_adventure_smart / _crpg_go_camp_for_stage / show_settings_modal / _apply_settings / _on_quality_preset`）；进入冒险时按 `_stage_rec + _stage_unlocked + claimed` 推导每位 NPC 的 `locked/available/active/ready/claimed` 状态；对话选项：接委托 · 打开写作台 / 看规则与原帖 / 问写作技巧 / 领取通关奖励 / 再写一版 / 离开；`_on_crpg_pickup` 幂等拾取；奖励横幅倒计时、头顶标记状态（ready 金脉冲 `!`、claimed 绿 `✓`、locked 隐藏、available/active 金/蓝 `!`）；`_show_result` 在 mastered 未领奖时加「回五门广场找导师领赏 →」。
  - 画质弹窗：`show_settings_modal`（780×680）4 档画质 + 4 个特效开关（Glow / SSAO / 阴影 / 粒子）+ 全屏 / 垂直同步 + 恢复默认；`_apply_settings` 调 `Scene3D.apply_quality` 与 `DisplayServer`；设置写入存档 `settings{...}`。
  - 存档新增 `crpg{met, claimed, pages}` 与 `settings{quality, fullscreen, vsync, glow, ssao, shadows, particles}`。
  - 启动页 / 启动台 / 教程 / 结果弹窗文案改为 CRPG 口径；`show_tutorial` 读 `crpg_tutorial`。
  - `_process` 追加 CRPG 小地图 / 工具提示 / 奖励横幅倒计时；`_unhandled_key_input` ESC 关对话。
  - CLI 新增 `--screen=adventure`、`--npc=<id>`、`--walk=x,z`、`--pickup=<page_id>`、`--screen=settings`、`--screen=result`、`--screen=tutorial`。
- **`scripts/Scene3D.gd`**：新增 `crpg` 等距相机模式（`_cam_base_pos=(0,14.2,14.4)`，fov 35，`portal_root.y=0.36`）；新增 `apply_quality` / `get_camera`；`_quality` 为 Dictionary。
- **`scripts/DataStore.gd`**：载入 `crpg_data.json`，提供 `crpg_npcs / crpg_world / crpg_rewards / crpg_hud / crpg_tutorial / crpg_npc / crpg_npc_by_stage`。
- **`tools/smoke.gd`**：全量重写为 CRPG 冒烟测试（启动→教程→冒险、HUD、点地移动、NPC 对话初识奖励、接委托进写作台、demo 提交、结果领赏按钮、领奖、拾取幂等、设置档位/开关、全部顶栏导航与弹窗）。
- **`tools/click_probe.gd`**：循环增加 `"adventure"`，检查 adventure 页 14 个按钮全部可命中。
- **`tools/capture.gd`**：启动后 `Input.warp_mouse(Vector2(4,4))`，防止 OS 光标悬停 tooltip 入镜。
- **`export_presets.cfg`**：版本 `3.1.0.0`，描述改为 `Karma & Quill — Godot 4 HD CRPG Edition`；导出过滤不变（`include_filter="data/*.json"`，`exclude_filter="ref/*,docs/*,tools/*,.cache/*"`）。
- **`project.godot`**：新增 `config/version="3.1.0-crpg"`，更新 `config/description`。
- **`build/KarmaQuill.exe` + `build/KarmaQuill.pck`**：v3.1 重新导出（exe 104,591,872 B / pck 955,960,396 B）。
- **`build/使用说明-Godot版.txt`、`README.md`**：更新到 v3.1 CRPG。

### 未改动（只读 / 保留）
- `C:\Users\12977\Doubao\chats\2026-12-22\new-chat-1\Karma & Quill\`（原 Electron exe、预览图、使用说明）：原 exe SHA-256 复核仍为 `D95005BA65FE5487465628D7EEB6751E17C1558CA853AD7F0BFA50294CFC438F`。
- `C:\Users\12977\Doubao\chats\2026-12-22\new-chat-1\KarmaQuill-build\`（原 HTML / JS / CSS / three.min.js）：原 HTML SHA-256 复核仍为 `9499b8fdf65bb455d5244670089a7f13f544258364805432c152544c82e81338`。
- 数据文件未动：`data/game_data.json`（20 帖 / 5 关 / 20 题 / 17 任务 / 12 徽章 / 4 步教程 / 文案）、`data/real_data.json`（20,274 条：Reddit 174 + Bluesky 20,100）、`data/data_manifest.json`。
- `build/KarmaQuill_save.json`：用户真实存档原样保留（1,729 B，未覆盖）。
- 3 个 GLB 高模与 v3.0 的 UI 贴图 / PBR 贴图 / Blender 建模脚本未动。

## v3.1 玩法与数值

| 状态 | 头顶标记 | 对话里可做什么 |
| --- | --- | --- |
| locked 未解锁 | 隐藏 | 去写作台练手 / 问问写作技巧 / 离开 |
| available 可接委托 | 金色 `!` | 接取委托 · 打开写作台 → / 看规则与原帖 / 问技巧 / 离开 |
| active 进行中（未到 85 分） | 蓝色 `!` | 接取委托 · 打开写作台 → / 看规则与原帖 / 问技巧 / 离开 |
| ready 可领奖励（已掌握未领） | 金色脉冲 `!` | 领取通关奖励（+15 Karma · +8 墨币 · +25 灵感）→ / 再写一版 / 规则 / 离开 |
| claimed 已领奖 | 绿色 `✓` | 再写一版 · 打开写作台 → / 规则 / 技巧 / 离开 |

- 初识奖励（首次对话）：+1 Karma / +2 墨币 / +5 灵感。
- 遗失书页 5 张：每张 +2 Karma / +3 墨币 / +4 灵感，拾取幂等。
- 进阶路径不变：第 1–3 关 0 Karma 解锁，第 4 关 120 Karma，第 5 关 420 Karma；85+ 分记「已掌握」。
- 画质档位：极致（100% · 4× MSAA · 全特效）/ 高默认（100% · 2× MSAA · 全特效）/ 中（86% · 无 MSAA/SSAO · Glow/阴影/粒子）/ 低（70% · 全特效关）；全屏、垂直同步、Glow、SSAO、阴影、粒子开关均即时生效并写存档。

## 截图对照（v5_final_*.png）

| 文件 | 内容 |
| --- | --- |
| `v5_final_01_launch.png` | 启动页（CRPG 文案 + 3D 书桌岛 + v3.1 CRPG 徽标） |
| `v5_final_02_home.png` | 启动台（Quick Start 横幅「回广场找导师领赏」、统计、四入口卡） |
| `v5_final_03_adventure.png` | 五门广场 CRPG 总览（HUD 角色牌、冒险手册、小地图、NPC 标记） |
| `v5_final_04_adventure_move.png` | 左键点地移动中（橘猫离开出生点走向广场左侧） |
| `v5_final_05_dialogue_ready.png` | 学者猫可领奖对话（金框头像、状态 pill、领奖/再写一版按钮） |
| `v5_final_06_dialogue_reward.png` | 初识奖励横幅 + 辩论猫对话（接取委托 · 打开写作台） |
| `v5_final_07_pickup.png` | 拾取遗失书页（+2 Karma · +3 墨币 · +4 灵感，书页 1/5） |
| `v5_final_08_settings.png` | 画面与画质设置弹窗（4 档 + 开关 + 恢复默认） |
| `v5_final_09_tutorial.png` | CRPG 冒险指南 4 步教程 |
| `v5_final_10_campaign.png` | 闯关页（3D 传送门群岛 + 5 张关卡卡） |
| `v5_final_11_studio.png` | 写作台（羊皮纸编辑 + RUBRIC + 模板） |
| `v5_final_12_result.png` | 提交评分结果（90 分 + 「回五门广场找导师领赏 →」） |
| `v5_final_13_archive.png` | 档案室（原帖/笔记本/单词卡片/徽章 + 3D 书籍星环） |
| `v5_final_14_real.png` | 真实原帖库（20,274 条筛选与分页） |
| `v5_final_15_real_post.png` | 真实原帖阅读弹窗（Reddit 来源，标题 + 元数据说明） |

截图使用 showcase 存档（`D:\Downloads\tmp\showcase_save.json`）拍摄，仅用于展示各状态，不写入 `build\KarmaQuill_save.json`。

## 测试与验证

```powershell
$env:TEMP='D:\Downloads\tmp'; $env:TMP='D:\Downloads\tmp'; $env:APPDATA='D:\KarmaQuill-godot\.cache\appdata'
# 交互冒烟（headless，干净存档）：期望 failures=0 passes=79
& 'D:\Tools\Godot\Godot_v4.8-stable_win64_console.exe' --headless --path 'D:\KarmaQuill-godot' --script 'res://tools/smoke.gd'
# 真实窗口 + 真实鼠标 e2e：期望 failures=0 passes=50
& 'D:\Tools\Godot\Godot_v4.8-stable_win64_console.exe' --path 'D:\KarmaQuill-godot' --resolution 1440x860 --script 'res://tools/e2e_crpg.gd'
# 点击命中探测：adventure 页 14 个按钮全部可命中（archive/real/studio 仅屏外按钮 null）
& 'D:\Tools\Godot\Godot_v4.8-stable_win64_console.exe' --headless --path 'D:\KarmaQuill-godot' --resolution 1440x860 --script 'res://tools/click_probe.gd'
# 重新导入 + 导出
& 'D:\Tools\Godot\Godot_v4.8-stable_win64_console.exe' --headless --path 'D:\KarmaQuill-godot' --import
& 'D:\Tools\Godot\Godot_v4.8-stable_win64_console.exe' --headless --path 'D:\KarmaQuill-godot' --export-release 'Windows Desktop' 'build/KarmaQuill.exe'
```

- 最终冒烟：`[smoke] DONE failures=0 passes=79 karma=41 badges=["first_reply", "historian"] cards=2`。
- 最终 e2e：50/50 通过（真实鼠标事件：hover tooltip、地面点击行走、自动走近 NPC 对话、对话面板点击不穿透、接委托 → 写作台、提交、回广场领奖、小地图点地/点菱形、书页拾取、画质设置、顶栏与首页整卡点击）。
- 导出验证：PCK 955,960,396 B，二进制内已确认包含 `crpg_data.json`（含更新后的教程文案）、`game_data.json`、`real_data.json`、`CrpgWorld.gd`、`CrpgMinimap.gd`、`FiligreeFrame.gd`、`Main.tscn` 与 3 个 GLB；`ref/`、`docs/`、`tools/`、`.cache/` 未进入 PCK。
- 新 exe 验证：`build/KarmaQuill.exe` + `KarmaQuill.pck` 复制到 `D:\Downloads\tmp\exetest_v31\`，用 `--screen=adventure --quit-after 300 --resolution 1440x860` 真实窗口运行，exit 0，stderr 为空。
- 测试输出日志在 `D:\Downloads\tmp\`；`build/` 内保留 exe、pck、使用说明与用户存档 `KarmaQuill_save.json`。

## 数据说明

- `data/game_data.json`：`subs` 5 社区、`campaign` 5 关 × 4 题、`posts` 20 篇（正文 + 嵌套评论）、`task_pool` 17、`badges` 12、`tutorial` 4 步、`UPGRADE_POOL`、`ANAD_REF`、`NB_FILTERS` 等全部来自原 `karma-and-quill.html`（8,602,159 B），未删减。
- `data/real_data.json`：`items` 20,274 条（Reddit 174：CringeAnarchy 36 / milliondollarextreme 87 / MensRights 51；Bluesky 20,100），字段 `id/source/community/date/title/body/topics/words/chars/sent/sourceId`。真实原帖库为纯阅读，不计分；游戏精编 20 帖在档案室。
- `data/crpg_data.json`：v3.1 五门广场数据（5 NPC 映射：艾达→AskHistorians、尼科→NeutralPolitics、墨墨→AmITheAsshole、苏苏→ExplainLikeImFive、皮皮→HistoryMemes；书页 `page_1`–`page_5`）。
- 原 Electron exe SHA-256：`D95005BA65FE5487465628D7EEB6751E17C1558CA853AD7F0BFA50294CFC438F`；原 HTML SHA-256：`9499b8fdf65bb455d5244670089a7f13f544258364805432c152544c82e81338`。

## 功能对照

| 原 HTML / Electron | Godot v3.1 |
| --- | --- |
| 启动页 + 3D 书桌岛 | `show_screen("launch")` + `Scene3D` study 场景，学者猫跟鼠标转头、羽毛笔/烛光/粒子浮动 |
| 首页 Quick Start / 统计 / 最近写作 | 启动台 `home`，橙金 Quick Start 按进度给下一步（如「回广场找导师领赏」），入口卡整卡可点 |
| 闯关页 5 关 + 人设数值 + 进度 | `campaign`：顶部人设条 + 5 张关卡卡 + 3D 传送门群岛（数字牌/宝石/5 色漩涡） |
| Writing Studio + 题目/模板/评分重点 | `studio`：左侧羊皮纸编辑器/字数进度/Submit，右侧原帖、RUBRIC、1-2-3 模板、升级短语 |
| 本地评分、修改建议、徽章 | `Grader.gd` 纯 GDScript：0–100 分、10 项 checks、升级短语、修改稿、Karma/XP/羽毛、12 徽章；结果弹窗发光评分环 + 回广场领赏入口 |
| 档案室（原帖/笔记本/卡片/徽章） | `archive` 四标签页：原帖 + 嵌套评论弹窗、逐关笔记本、单词卡片、徽章墙；背景为 3D 书籍星环 |
| Real threads（20,274 条） | `real`：来源/22 话题/关键词筛选、分页每次 +30、阅读全文弹窗 |
| 教程弹窗、人设弹窗、规则弹窗 | 全部用 Godot Control，v3.1 教程改为 CRPG 冒险指南 4 步 |
| （v3.1 新增）CRPG 广场 | `adventure`：点击移动的 3D 五门广场、5 学者猫 NPC、对话接委托、头顶标记、书页拾取、冒险手册、小地图、奖励横幅 |
| （v3.1 新增）画质设置 | 顶栏「画质」/ 冒险快捷条「画质」：4 档画质 + 全屏/垂直同步 + 4 特效开关，即时生效并存档 |

## 构建流程（如需重做）

```powershell
$env:TEMP='D:\Downloads\tmp'; $env:TMP='D:\Downloads\tmp'; $env:APPDATA='D:\KarmaQuill-godot\.cache\appdata'
# 1) （仅 v3.0 高模重做时需要）生成 2K PBR 贴图与 UI 美术 / 用 Blender 重建 GLB
python D:\KarmaQuill-godot\tools\gen_textures.py
python D:\KarmaQuill-godot\tools\gen_ui_art.py
$env:KQ_SCENES='study,portal,archive'
& 'D:\Tools\Blender\blender-5.3.1-windows-x64\blender.exe' --background --factory-startup --python 'D:\KarmaQuill-godot\tools\blender_build_hd.py'
# 2) 导入 + 导出
& 'D:\Tools\Godot\Godot_v4.8-stable_win64_console.exe' --headless --path 'D:\KarmaQuill-godot' --import
& 'D:\Tools\Godot\Godot_v4.8-stable_win64_console.exe' --headless --path 'D:\KarmaQuill-godot' --export-release 'Windows Desktop' 'build/KarmaQuill.exe'
```

> 注意：`build\KarmaQuill_save.json` 是用户真实存档；重新导出只覆盖 exe/pck，不会动它。不要把 `.cache\karma_save.json` 的开发/截图存档拷进 `build\`。