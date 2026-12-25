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