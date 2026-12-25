# LOG — Karma & Quill v4.0「油画五门镇」24 小时开发日志

> 每轮追加一条：时间 / 轮次 / 任务 / 改动文件 / 验证结果 / 截图 / 下一步 / 阻塞。

## R0 — 2026-12-25 22:50–23:00 +08:00（准备轮，人工/主代理）

- 任务：备份 v3.1、建立数据基线与每轮校验、编写美术圣经/游戏设计/24 轮计划/总指令/状态文件、git 基线。
- 备份：`backup/v3.1_before_v4/build/`（KarmaQuill.exe 104,591,872 B；KarmaQuill.pck 955,960,396 B；使用说明；KarmaQuill_save.json 2,099 B 副本）；`backup/v3.1_before_v4/project/`（scripts、scenes、data、tools、docs、project.godot、export_presets.cfg、icon、README，合计约 50.5 MB）。
- 数据快照：`docs/v4/24h/data_baseline.json`
  - `data/game_data.json` sha256 `ee5b0fdf2579dc538f645442a2910ad2d87432bc1fbd28d7866c7ddceadf48a8`（118,374 B）
  - `data/real_data.json` sha256 `24346a760d3ac0e04e789e0d7b4df1ff5efad5828dc0ce709672321dab6283d9`（8,030,377 B）
  - `data/data_manifest.json` sha256 `98850638a75bbac0b1d85e8dfdd8b7abf898eeae8b77c3ba635adee2aeb75fec`（3,859 B）
  - `build/KarmaQuill_save.json` sha256 `b0fbd53ae1d564fa113a2089e5146170ffed5839190b8041be323a575ac7d4e2`（2,099 B，22:41 用户游玩过，本次已备份；自动化永不覆盖）
  - 数量：subs 5、posts 20、campaign 5、每题数 [4,4,4,4,4]、questions 20、task_pool 17、badges 12、tutorial steps 4、real_items 20274（Reddit 174 / Bluesky 20100）、crpg npcs 5、pickups 5。
- 新增文件：
  - `tools/verify_data_v4.py`（数据完整性守卫）
  - `tools/verify_v4.ps1`（数据 + smoke；`-Full` 追加 e2e）
  - `docs/v4/ART_BIBLE.md`、`docs/v4/GAME_DESIGN.md`
  - `docs/v4/24h/PLAN.md`、`MASTER_PROMPT.md`、`STATE.md`、`LOG.md`、`data_baseline.json`
- 基线验证（`verify_v4.ps1 -Full`，日志 `D:\Downloads\tmp\verify_v4_r0.log`）：
  - `[data] OK: game_data sha=ee5b0fdf2579 posts=20 campaign=5 q=20 badges=12 | real=20274 (Reddit 174 / Bluesky 20100) | crpg npcs=5 pickups=5`
  - `[smoke] DONE failures=0 passes=79 karma=41 badges=["first_reply", "historian"] cards=2`
  - `[e2e] DONE failures=0 passes=50`
  - `[verify_v4] RESULT: OK`
- 截图：无（R0 为基线轮）。
- git：`git init`（main），基线提交 `1f5aef9`，tag `v3.1-baseline`；`.gitignore` 排除 `.godot/ .cache/ assets/ ref/ build/ backup/ docs/screenshots/ *.log`。
- 定时任务：2026-12-25 22:57 创建成功（本地电脑 LAPTOP-ENUAE7KJ，状态 Active；RRULE `DTSTART:20261226T000700` + `FREQ=HOURLY;COUNT=24`；首次触发 2026-12-26 00:07，之后每小时第 7 分钟，共 24 轮；时区 Asia/Shanghai）。
- 下一步：R01 油画后处理基础（`shaders/painterly.gdshader` + `scripts/Painterly.gd` + `Scene3D` 参数接口 + 2 张对照截图）。
- 阻塞：无。

## R01 — 2026-12-26 00:16–00:26 +08:00（油画后处理基础）

- 任务：油画后处理基础（`shaders/painterly.gdshader` + `scripts/Painterly.gd` + Scene3D 参数接口；只作用 3D 场景层不糊 UI；低画质自动关）。
- 改动文件：
  - 新增 `shaders/painterly.gdshader`：CanvasItem 后处理（`hint_screen_texture`）。4 象限 Kuwahara 笔触（`brush_taps` 1–4，采样步长 `brush_px` 屏幕像素）+ 亮度梯度墨线勾边（`edge_darken`）+ 色板调色（饱和度 0.82 / 对比 1.06 / 墨绿 `#1d2a26` 暗部→旧纸 `#e6d8b8` 亮部色相偏移 `palette_mix`）+ 静态画布颗粒（`grain`）+ 暗角（`vignette`）；`enabled=false` 直通原画面。
  - 新增 `scripts/Painterly.gd`（`class_name KQPainterly`，extends CanvasLayer）：`layer=0`，全屏 ColorRect + ShaderMaterial；API `set_params()` / `get_params()` / `apply_quality(q, settings)`，预设 ultra(4 taps,1.6px,强度1.0) / high(3,1.5,0.9) / medium(2,1.2,0.75) / low(关闭)；已预留 R19 设置键 `painterly`(bool) / `painterly_strength` / `painterly_grain` / `painterly_vignette`。
  - 修改 `scripts/Scene3D.gd`：`_ready()` 调 `_build_painterly()`；`apply_quality()` 末尾按画质档调用 `painterly.apply_quality(q, _quality)`；新增 `set_painterly_params(Dictionary)` / `get_painterly_params()`；`get_debug_info()` 增 `painterly` 字段；`preload("res://scripts/Painterly.gd")` 不依赖全局类缓存。
  - 新增 `tools/painterly_probe.gd`：真实窗口加载 Main.tscn，校验层级/预设/开关并截 launch 与 adventure 的 on/off 图。
- 层级方案：3D 世界的渲染 → `Scene3D/PainterlyPost`（CanvasLayer 0，全屏后处理）→ `UI`（CanvasLayer 1，全部 Control UI）。后处理位于 3D 与 UI 之间，因此只滤镜 3D 场景，不糊 UI。
- 验证结果：
  - `pwsh -NoProfile -File D:\KarmaQuill-godot\tools\verify_v4.ps1`（R01 非 UI/交互轮，未加 -Full；日志 `D:\Downloads\tmp\verify_v4_r01.log`）：
    - `[data] OK: game_data sha=ee5b0fdf2579 posts=20 campaign=5 q=20 badges=12 | real=20274 (Reddit 174 / Bluesky 20100) | crpg npcs=5 pickups=5`
    - `[smoke] DONE failures=0 passes=79 karma=41 badges=["first_reply", "historian"] cards=2`
    - `[verify_v4] RESULT: OK`
  - `tools/painterly_probe.gd`（日志 `D:\Downloads\tmp\painterly_probe.log`）：`DONE fails=0`，12 项检查全过：viewport 1440×860；painterly layer=0、UI layer=1；shader_ok=true；high 默认开且 taps=3；low 自动关；medium taps=2 开；ultra taps=4 开；`set_painterly_params(enabled=false/true)` 生效与恢复。
  - `--headless --import` exit=0，无 shader/脚本错误（`KQPainterly` 注册成功）。
- 截图（`docs/screenshots/`）：
  - `v4_round-01_launch.png`（开）/ `v4_round-01_launch_off.png`（关）/ `v4_round-01_compare_launch.png`（左右对比）
  - `v4_round-01_adventure.png`（开）/ `v4_round-01_adventure_off.png`（关）/ `v4_round-01_compare_adventure.png`（左右对比）
- 开关对比（像素统计）：
  - launch：全图平均绝对差 5.918，62.9% 像素变化>2；3D 猫区域均值 17.06 / 97.9% 变化；标题盒均值 0.71（盒内主要差异来自文字间隙透出的 3D 背景），不透明标题字形像素 98.5% 完全一致（≤1 级：100%），橙色主按钮文字/底色 99.9% 完全一致。
  - adventure：全图均值 10.318，72.5% 变化>2；3D 广场中心均值 17.71 / 98.5% 变化；顶栏变化>2 的像素 0.0%；不透明 UI 像素：顶栏白字 100% 完全一致、底栏橙色按钮 100% 完全一致、冒险手册白字 99.0% 完全一致（≤1 级 100%）。半透明面板（小地图/卡片）会透出被滤镜后的 3D 背景，属预期。
  - 观感：Kuwahara 把小细节合并成笔触块面，墨线压暗轮廓，低饱和+墨绿暗部/旧纸亮部偏色，暗角加强；3D 世界内的 Label3D 名牌也会被滤镜轻微柔化（R07–R09 接入新镇/肖像/对话 HUD 时改由 UI 浮层承担）。
- 下一步：R02 UI 主题与组件库 v4（`tools/gen_ui_art_v4.py` → `assets/ui_v4/`；`UiKitV4.gd` 颜色/旧纸面板/墨线按钮/页签/XP 条/技能行/肖像框/内心声音列/骰子；旧 UiKit API 保持兼容）。
- 阻塞：无。

## R02 — 2026-12-26 02:16–02:39 +08:00（UI 主题与组件库 v4）

- 任务：R02 UI 主题与组件库 v4（旧纸/墨线/赭金/铁锈红/雾蓝调色板、九宫格旧纸面板、墨线按钮、页签、XP 条、技能行、肖像框、6 内心声音列、2d6 骰子；生成 UI 美术；旧 `UiKit.gd` 兼容不改）。
- 改动文件（R02 代码提交 `b11da52`）：
  - 新增 `tools/gen_ui_art_v4.py`：PIL/numpy 程序化生成，SEED=20261226 可复现；只读加载 `C:/Windows/Fonts` 的 simkai/simhei/msyh 渲染“已结案/已掌握”印章字样；输出 28 个 PNG + `manifest.json` 到 `assets/ui_v4/`（共约 1.06 MB）。
    - 清单：`paper_panel.png`(192²/slice36)、`paper_sheet.png`(256²/28)、`paper_dark.png`(192²/36)、`divider_ink.png`、`divider_ochre.png`、`tab_underline.png`、`btn_{primary,secondary,danger,ghost}_{normal,hover,pressed}.png`(128×56/20,18)、`stamp_seal.png`、`stamp_closed.png`、`stamp_mastered.png`、`vignette.png`、`paper_grain.png`、`portrait_frame.png`、`portrait_bg.png`、`xp_track.png`、`xp_fill.png`、`die_face.png`。
    - 因 `.gitignore` 忽略 `assets/`，本次用 `git add -f` 把 `assets/ui_v4/*.png` 与 `manifest.json` 纳入 git（`.png.import` 由导入生成不入库）。
  - 新增 `scripts/UiKitV4.gd`（`class_name KQUiV4`）：v4 调色板（C_NIGHT `#1d2a26` / C_DEEP `#101815` / C_PAPER `#e6d8b8` / C_OCHRE `#b78445` / C_RUST `#9e3b2f` / C_MIST `#6f8f9a` / C_LAMP `#ffb45a` / C_INK `#1a1714` / C_BONE `#f2ead8` 等）、6 内心声音顺序与颜色（考据/逻辑/修辞/共情/辩才/淡定）、4 属性与 `skill_defs()`、素材加载 `load_tex/has_tex/check_art`、组件工厂 `paper_panel/dark_panel/ink_button/ink_tabs/xp_bar/skill_row/portrait_frame/voice_column/die_roll/label/hsep/pill/vignette_overlay/grain_overlay/stamp` 等。
  - 新增 `scripts/ui_v4/` 8 个组件（只依赖旧 `KQUi` 字体，不反向引用 `KQUiV4`，旧 `scripts/UiKit.gd` 一字节未改）：
    - `KQPaperPanel.gd`（paper/sheet/dark 三态 StyleBoxTexture 九宫格）、`KQInkButton.gd`（primary/secondary/danger/ghost，normal/hover/pressed，small，禁用态复用 normal 纹理 alpha 0.4）、`KQInkTabs.gd`（tab_changed、赭金下划线）、`KQXPBar.gd`（Lv 徽章 + 墨槽 + 赭金填充 + 25/50/75% 刻度 + “x / y XP”）、`KQSkillRow.gd`（菱形点 + `+` 按钮，`plus_pressed`）、`KQPortraitFrame.gd`（272×240 肖像槽 + 占位“喵” + 叠框 + 状态 pill，预留 `set_portrait_control` 给 R08 实时肖像）、`KQVoiceColumn.gd`（6 声音竖列，`voice_pressed/speak/activate/silence/reset`，未触发 55% 透明显示“……”）、`KQDieRoll.gd`（2d6，0.6s 滚动动画，6/6 金框、1/1 锈红框，`roll_finished`，即时模式供测试）。
  - 新增 `tools/ui_v4_probe.gd`：真实窗口 1440×860 组件画廊（旧纸卷宗/墨绿 HUD/声列/肖像/骰子），自动断言 + 截图。
  - 修改 `tools/e2e_crpg.gd`：`_move_mouse()` / `_click_canvas()` 在 `push_input` 合成鼠标事件前先 `Input.warp_mouse(_canvas_to_window(pos))` 并等 1 帧；其余 50 项断言一字未改。
- 遇到的问题与处理：
  - 首轮 probe 65 项中 1 项 FAIL + 截图自查 2 处观感问题：① 没有 disabled 贴图导致 `btn_*_disabled` 走 StyleBoxFlat 回退 → 改为复用 `btn_<kind>_normal.png` + modulate alpha 0.4；② 铁锈红 danger 按钮配墨黑字对比不足 → primary/ghost 用墨黑字、secondary/danger 用骨白字；③ 肖像状态 pill 在旧纸上看不清 → 改为墨绿深底(alpha 0.90)+状态色描边+提亮字。返工后 probe 65/65 PASS，截图复查通过。
  - `verify_v4.ps1 -Full` 首跑与 e2e 单跑均 47/50，3 项 hover 失败（tooltip 文本已正确生成但 `crpg_tooltip.visible=false`）。定位：R01 `painterly_probe.gd` 把真实 OS 光标停在左上角 (4,4)，位于顶栏 `PanelContainer@16`(0,0,1440,64) 内；`Viewport.gui_get_hovered_control()` 跟随 OS 光标，于是 `CrpgWorld._update_hover()` 每帧判定“鼠标在 UI 上”→ `_clear_hover()` 清掉 hover；e2e 的 `push_input` 不会移动 OS 光标，故 3 项 hover 必挂。属测试合成输入与 OS 光标脱节（R01/R02 未改 Game/CrpgWorld 逻辑），修 e2e 辅助函数同步 warp 光标后 50/50。
- 验证结果：
  - `godot --headless --path D:\KarmaQuill-godot --import`：exit=0，新 9 个全局类注册成功、无 parse error（日志 `D:\Downloads\tmp\import_r02.log`）。
  - `tools/ui_v4_probe.gd`（日志 `D:\Downloads\tmp\ui_v4_probe.log`）：`[ui_v4] DONE passes=65 failures=0 total=65`；verify 标签：
    - `[data] OK: game_data sha=ee5b0fdf2579 posts=20 campaign=5 q=20 badges=12 | real=20274 (Reddit 174 / Bluesky 20100) | crpg npcs=5 pickups=5`
    - `[smoke] DONE failures=0 passes=79 karma=41 badges=["first_reply", "historian"] cards=2`
    - `[e2e] DONE failures=0 passes=50`
    - `[verify_v4] RESULT: OK`（日志 `D:\Downloads\tmp\verify_v4_r02_final.log`；e2e 修复后单跑日志 `D:\Downloads\tmp\e2e_r02_retry2.log`）
- 截图（`docs/screenshots/`）：
  - `v4_round-02_components.png`（1440×860，最终版）：旧纸卷宗面板、墨绿 HUD 面板、4 类墨线按钮（含禁用态）、页签、XP 条、技能行、肖像框（“可交谈”状态 + “喵”占位）、6 内心声音列（已触发/未触发）、2d6 骰子（普通/大成功/大失败）、印章；已 Read 自查两轮，无文字截断、无重叠、无《极乐迪斯科》原资产。
- 说明 / 兼容性：旧 `scripts/UiKit.gd`（KQUi，`C_ORANGE #ff6a2a` 等）零改动，probe 断言旧调色板/字体/控件工厂仍可用；Game.gd 尚未切换到 v4 主题（R03 做全页面换皮）。
- 数据与只读约束：`data/game_data.json`、`data/real_data.json`、`data/data_manifest.json`、`build/KarmaQuill_save.json` 均未改；C 盘只读参考未碰；仅读取系统字体渲染文字。
- 下一步：R03 全页面换皮（不删功能）——`Game.gd` 切到 v4 主题：顶栏、启动页、启动台、闯关、冒险 HUD、档案室、原帖库、写作台、弹窗；全部旧入口/按钮保留；验收 `verify_v4.ps1 -Full` PASS；截图 launch/home/campaign/studio/archive/real（round-03）。
- 阻塞：无。

## R03 — 2026-12-26 03:15–03:33 +08:00（全页面换皮，不删功能）

- 任务：R03 全页面换皮——`Game.gd` 切到 v4 主题（旧纸/墨绿/赭金），保留全部旧页面、入口、按钮与“看帖子 → 写英文回复 → 评分”核心玩法。
- 改动文件（R03 代码提交 `92fbc25`，+698/−146）：
  - `scripts/Game.gd`：
    - 新增 v4 reskin 基础设施（约 400 行）：`_v4_walk/_v4_reskin/_v4_reskin_overlay` 遍历已建 UI，把旧深蓝平铺面板换成 `assets/ui_v4/paper_sheet.png` 旧纸案卷（paper 模式：启动台/闯关/档案室/原帖库/写作台；含 TextEdit 的暗框保留 `paper_dark.png`）或 `paper_dark.png` 墨绿 HUD（adventure/弹窗）；旧按钮映射到 `btn_{primary,secondary,danger,ghost}_{normal,hover,pressed}.png` 9-slice；药丸/徽章/进度条/OptionButton/LineEdit/分隔线/ColorRect/TextEdit 光标与选区按 v4 调色板重着色；标签/富文本按“在纸上/在墨上”分别 re-ink（暖橙赭金→纸面深赭 `#8a4a1e` 或暗面 `#d6a565`）。
    - `_gradient_rect` 统一经 `_v4_bg_tint` 转墨绿/赭金光晕；`show_screen` 后对当前屏幕 reskin（adventure 用 dark，其余 paper）；`_modal_begin` 延迟到内容建完再 `_v4_reskin_overlay`（教程/人设/设置/评分结果/真实原帖/确认弹窗）；`_crpg_render_dialogue`、`_crpg_show_reward`、`_crpg_refresh_tracker` 末尾动态 reskin。
    - 顶栏：墨绿底 + 2px 赭金线 + `divider_ochre.png`；导航改 `KQInkButton`（当前页 `primary` 赭金、其余 `secondary` 墨绿）；状态 pill 墨绿底状态色描边；`?`/`画质` 为 `secondary small`；头像圆框赭金边；toast 改 `paper_dark.png`。
    - 启动页 `_build_launch` 手工重做（root `v4_skip_subtree`）：墨绿渐晕+赭金顶光；kicker pills 含 `v4.0 · 油画五门镇`；72 号衬线标题 `Karma & Quill`；副标题「在五门镇的石板路上散步、找学者猫接委托……」；三按钮 `进入五门广场 →`(primary) / `冒险指南`(secondary) / `先逛逛真实原帖`(secondary)；右下导师卡改 `KQPaperPanel("sheet")` 旧纸卡；保留全部旧文案与 3 个数值。
    - 启动台 `_build_home`：`人设与存档` 在暗底修成 `secondary`；快速开始 banner 由旧橙色位图改为 `KQPaperPanel` 旧纸委托案卷卡（`快速开始 · 五门广场` pill、下一份委托标题、说明、两按钮、深墨圆框头像），整卡可点、内部按钮独立；`_stat_card` 4 张改旧纸卡（`paper_sheet`、v4 强调色、自定义赭金进度条）；`_feature_card` 4 张改旧纸卡（v4 徽章、`OPEN →`、墨色标题、墨软说明、赭金 link CTA），去掉固定高度避免第 4 张说明撑出裁切。
    - 写作台 `_refresh_editor_stats`：达标 `#58cfae`、超/不足 `C_OCHRE_LIGHT`、ANAD 状态按墨底配色。
  - 新增 `tools/r03_shots.gd`（临时截图探针，真实窗口 1440×860 截 launch/home/campaign/studio/archive/real/adventure/settings 共 8 张）。
- 遇到的问题与处理（截图自查 2 轮）：
  - 首轮截图 4 个问题：① 顶栏当前页用 `ghost` 深墨字落在墨绿底上几乎不可见（`冒险/闯关/档案室/原帖库` 各页当前项消失）→ active 改 `primary` 赭金 chip；② 暗底 `ghost`/透明按钮（`先逛逛真实原帖`、`人设与存档`、设置 `关闭 ×`/`恢复默认`）字色过暗 → `_v4_style_button` 在非纸面把透明按钮映射为 `secondary`，link/flat 按钮深色字改纸浅色；③ `KQUi.C_ORANGE_LIGHT #ffb15c` 与 v4 调色板 `C_LAMP #ffb45a` 距离 <0.03，被 `_v4_is_palette_color` 误判为“已是 v4 色”而跳过 re-ink，导致纸面 `评分重点/RUBRIC`、`1·2·3 模板`、`阅读全文 →`、筛选命中数仍是亮橙 → 重写 `_v4_text_color`：纸面只保留墨色/墨软/深赭，其余暖色一律映射，且不再用调色板近色短路强调色；④ 启动台第 4 张功能卡说明较长、固定 174 高导致 CTA 贴边 → 去掉固定最小高度由内容撑开。返工后 8 张截图复查通过：中文清晰、无截断重叠、旧页面入口齐全、`#1d2a26/#e6d8b8/#d6a565` 配色统一；未使用《极乐迪斯科》任何原资产。
- 验证结果（日志 `D:\Downloads\tmp\verify_v4_r03_final.log`、`import_r03b.log`、`r03_shots2.log`）：
  - `godot --headless --path D:\KarmaQuill-godot --import`：exit=0，无 parse/script error。
  - `pwsh -NoProfile -File D:\KarmaQuill-godot\tools\verify_v4.ps1 -Full`（UI 轮次）：
    - `[data] OK: game_data sha=ee5b0fdf2579 posts=20 campaign=5 q=20 badges=12 | real=20274 (Reddit 174 / Bluesky 20100) | crpg npcs=5 pickups=5`
    - `[smoke] DONE failures=0 passes=79 karma=41 badges=["first_reply", "historian"] cards=2`
    - `[e2e] DONE failures=0 passes=50`
    - `[verify_v4] RESULT: OK`
- 截图（`docs/screenshots/`，1440×860，均已 Read 自查）：`v4_round-03_launch.png`、`v4_round-03_home.png`、`v4_round-03_campaign.png`、`v4_round-03_studio.png`、`v4_round-03_archive.png`、`v4_round-03_real.png`、`v4_round-03_adventure.png`、`v4_round-03_settings.png`。
- 数据与只读约束：`data/game_data.json`、`data/real_data.json`、`data/data_manifest.json`、`build/KarmaQuill_save.json` 均未改（verify data 哈希一致）；C 盘只读原版/原工程未碰；仅写 `D:\KarmaQuill-godot\`。
- 已知限制 / 留给后续轮：v4 的皮肤目前以 reskin walker 为主，冒险对话状态 pill 统一成墨绿底（R09 重做对话 HUD 时细分颜色）；启动台 banner 头像仍为方形（R08 实时肖像/头像框时处理）；旧 `UiKit.gd`、旧页面逻辑与测试文案未改。
- 下一步：R04 Blender 油画书桌岛——`tools/blender_painted_common.py` + `tools/blender_study_painted.py` → `assets/models/study_island_painted.glb`；Blender 预览渲染；不覆盖旧 GLB；验收 GLB 存在且 ≤90MB、`godot --headless --import` 无错、`v4_round-04_study_blender.png`。
- 阻塞：无。