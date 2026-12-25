# STATE — Karma & Quill v4.0「油画五门镇」24 小时轮次状态

- project: `D:\KarmaQuill-godot`
- round: 1
- status: `ready_for_round_2`
- next_round: 2
- next_task: `R02 UI 主题与组件库 v4（tools/gen_ui_art_v4.py → assets/ui_v4/ + UiKitV4.gd）`
- carry_over: []
- blockers: []
- last_verified: 2026-12-26 00:24 +08:00（R01：data PASS / smoke 79 PASS；painterly_probe 12 checks PASS）
- last_green_commit: `6d581cf`（R01 油画后处理基础，verify PASS + painterly probe 12/12）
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
| R02 | pending | UI 主题与组件库 v4 |
| R03 | pending | 全页面换皮 |
| R04 | pending | Blender 油画书桌岛 |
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