# Karma & Quill（因果与羽毛笔）

用 **Godot 4 + Blender** 制作的油画风 3D 英语写作 CRPG —— 把「读帖子 → 写英文回复 → 拿评分」做成可以在雨夜小镇里走动、和学者猫对话、掷 2d6 技能检定、经营思维阁与文具书摊的完整角色扮演游戏。

![The Painted Five Gates](docs/gallery/01-town-atmosphere.png)

## 玩法

- **核心循环**：读一道真实风格的英文提问帖 → 在 Writing Studio 写 100 词以上英文回复 → 评分 0–100，给出得分点、亮点、逐句建议与升级表达；85 分以上「掌握」该题，回去找守门猫领 Karma、金币、灵感与经验。
- **可行走的 3D 小镇**：五门广场（The Painted Five Gates），支持点击移动；雨丝、雾气、路灯闪烁、湿地面反射；带守门猫标记的小地图和可收集的发光书页。
- **五只学者猫**：Ada、Nico、Momo、Susu、Pip 各守一门，均有实时肖像、对话与 2d6 技能检定。
- **CRPG 系统**：4 项属性、6 项技能、白/红 2d6 检定、思维阁（8 个思维、3 个槽位）、文具书摊（12 件文具、4 个装备槽）、案卷册（5 门 × 4 题）、12 枚徽章、五档声望、等级/经验/奖励循环，以及 20,274 条 MADOC 真实帖子阅读库。
- **油画风渲染**：Kuwahara 后处理 Shader、画布颗粒、暗角、笔触强度调节，4 档画质预设与全屏 / 垂直同步 / 泛光 / SSAO 开关。
- **全英文界面**：所有玩家可见文本、UI 素材、测试与文档均已完成英文版。

## 截图

| | |
|---|---|
| ![](docs/gallery/01-town-atmosphere.png) 五门镇（雨夜） | ![](docs/gallery/02-home.png) 首页与 3D 书桌岛 |
| ![](docs/gallery/03-writing-studio.png) 写作工坊 | ![](docs/gallery/04-dialogue-scholar-cat.png) 学者猫对话 |
| ![](docs/gallery/05-casebook.png) 案卷册 | ![](docs/gallery/06-bookstall.png) 文具书摊 |

## 技术栈

- **引擎**：Godot 4.8（Forward+）、GDScript；主场景 `scenes/Main.tscn` 组合 Game + Scene3D + Painterly + CrpgWorld。
- **Shader**：自写 Kuwahara 油画后处理（`shaders/painterly.gdshader`）与空间材质。
- **3D 美术**：Blender 5.3 Python 脚本生成 4 个 GLB 场景模块（五门镇、书桌岛、潮汐档案馆、学者猫）。
- **2D / UI / 音频**：Python 程序化生成 UI 套件与音效，`scripts/ui_v4/` 中为自绘主题控件。
- **数据**：哈希锁定的 JSON 数据集 + Python 校验/筛选工具。
- **测试**：PowerShell 测试入口、无头 GDScript 冒烟测试（800+ 断言）、真实窗口 E2E（306 项检查）、单会话全流程回归（134 项检查）。

## 目录结构

| 路径 | 内容 |
| --- | --- |
| `project.godot`、`export_presets.cfg`、`scenes/Main.tscn` | Godot 工程、Windows 导出预设、主场景 |
| `scripts/Game.gd` | 主界面与玩法控制器（页面、写作工坊、结算弹窗、RPG 面板、HUD、设置、音频） |
| `scripts/CrpgWorld.gd`、`CrpgMinimap.gd`、`PortraitRig.gd` | 3D 五门镇、小地图、实时肖像 |
| `scripts/Scene3D.gd`、`Painterly.gd`、`shaders/painterly.gdshader` | 3D 场景、光照、天气、Kuwahara 后处理 |
| `scripts/RpgSystem.gd`、`Grader.gd`、`StudioCommentary.gd`、`DataStore.gd` | RPG 规则、作文评分、内心声音、数据读取 |
| `scripts/UiKit.gd`、`UiKitV4.gd`、`scripts/ui_v4/` | 主题组件库与 v4 控件 |
| `data/` | 游戏数据、20,274 条 MADOC 帖子（`real_data.json`）、RPG 规则与内容 |
| `assets/` | GLB 模型、材质贴图、UI 美术、头像、音频 |
| `tools/` | Blender/美术/音频生成脚本、校验脚本、测试套件 |
| `docs/v4/` | 美术规范、游戏设计与开发日志 |

## 运行方式

环境要求：**Godot 4.8** 标准版即可打开或导出工程；Python 3.11+ 仅用于可选的素材生成；Blender 5.3+ 仅用于重建 GLB 场景。

1. 克隆本仓库。
2. 用 Godot 4.8 导入 `project.godot`（首次导入会重建 `.godot/` 缓存）。
3. 按 **F5** 运行，或用自带的 *Windows Desktop* 预设导出 exe。

> **直接下载可玩版：** 从 [v4.0 Release](https://github.com/leon1297711-crypto/KarmaQuill/releases/tag/v4.0) 下载 `KarmaQuill.exe`、`KarmaQuill.pck` 和 `HOW_TO_RUN.txt`，放进同一个文件夹双击 `KarmaQuill.exe` 即可运行。PCK 约 1.02 GB，所以不提交进 Git；也可用 `export_presets.cfg` 本地导出。

### 复现测试

```powershell
pwsh -NoProfile -File tools/verify_v4.ps1        # 数据完整性 + 800+ 无头冒烟断言
pwsh -NoProfile -File tools/verify_v4.ps1 -Full  # 追加真实窗口 1440×860 E2E
```

`tools/verify_v4.ps1` 顶部保留了作者本机的 `D:\...` 路径（`$root`、`$godot`），在其他机器运行前改成本地路径即可。

## 数据来源与致谢

- `data/real_data.json` 中的帖子文本来自 **MADOC** 数据集（Zenodo 记录 `14637314`），采用 **CC BY 4.0** 许可 —— 含 Reddit 174 条、Bluesky 20,100 条，已做安全内容筛选；复用需保留署名。
- 仓库内全部代码、程序化生成的 UI/美术/音频均为 Karma & Quill 原创。

## 许可

源代码采用 [MIT](LICENSE) 许可；来自 MADOC 的文本数据仍遵循 **CC BY 4.0**。