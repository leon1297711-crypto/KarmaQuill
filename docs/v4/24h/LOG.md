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