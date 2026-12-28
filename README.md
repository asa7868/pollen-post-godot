# 蜜野邮差 · Pollen Post

一款桌面单人解谜游戏。一次直飞花一枚邮票，风叶可以免费改变方向。依次盖好邮戳，把同一封信送进蜂巢。八关最短路线由三步增加到十二步，最后一关没有多余邮票。

![风叶小径的预判转向](previews/03-windleaf.png)

## 开始

从 [Godot 官方归档](https://godotengine.org/download/archive/4.5.1-stable/) 准备 **Godot 4.5.1 Standard**。在项目管理器导入 `reference/project.godot`，运行主场景。也可在本目录调用已安装的 Godot 可执行文件。下文的 `godot` 代表此文件，Windows 终端建议指定 `Godot_v4.5.1-stable_win64_console.exe` 的绝对路径。工程不包含引擎。

```sh
godot --path reference
godot --path prompt/starter
```

| 操作 | 效果 |
|---|---|
| 方向键、WASD，或点击同一行或列 | 朝指定方向起飞。到边缘、树桩前或下一朵目标花时自动停下 |
| 同行同列悬停 | 虚线预览实际路线。进入风叶会顺箭头转弯 |
| H 或提示按钮 | 给出当前预算内最短解的第一步。提示固定显示到发出下一条操作指令 |
| Z / R | 撤回一次飞行 / 重开当前关。胜负后仍能撤销 |
| 回车或主按钮 | 成功后进入下一关。末关成功后可回到第一关 |
| L 或右上角 | 有中文系统字体时切换中英文 |

进入蜂巢前必须集齐邮戳。到达时即使用完最后一票也能送达。进度留在当前会话，重启从第一关开始。没有倒计时、账号、付费机制、广告、音乐或远程服务。

## 发题和评测

只把 `prompt/` 整个目录发给答题者。里面有 [原始需求](prompt/BRIEF.md)、可单独运行的八关地图浏览器与 [来源和许可](prompt/SOURCES.md)。其余目录供评审保留，包含解题路线和参考实现。

| 路径 | 用途 |
|---|---|
| [reference](reference/) | 可玩版本。入口 main.tscn，输入与界面 main.gd，状态逻辑 mail.gd |
| [ACCEPTANCE.md](ACCEPTANCE.md) | 需求对照、复现命令、可执行验收、实测计数与故障注入 |
| [PLAYTEST.md](PLAYTEST.md) | Agent 试玩路线、操作期望和 100 分量表 |
| [PROCESS.md](PROCESS.md) | 设计改动、AI 参与及实机检查记录 |
| [author/expect.py](author/expect.py) | 可选独立预期生成器，读取发题地图。运行游戏和核验现有结果都不需 Python |
| [previews](previews/) | 1360 × 820 图形运行截图，含开局、风向预判、失败、末关和完成状态 |

## 复现环境

实测 Windows x64、Godot `4.5.1.stable.official.f62fdbde1`、GDScript、GL Compatibility、OpenGL 3.3。逻辑画布 1360 × 820，默认窗口 1190 × 718，等比缩放。通过 PowerShell 7.6.9 检查脚本和 Python 3.12.10 独立预期核验。其他平台未进行实机验证。系统字体会影响字形，缺少中日韩字形时自动选择英文。

Windows 官方标准版压缩包为 `Godot_v4.5.1-stable_win64.exe.zip`。使用官方 [SHA-512 校验文件](https://github.com/godotengine/godot-builds/releases/download/4.5.1-stable/SHA512-SUMS.txt) 核对下载后运行，无须导出模板、.NET、网络连接或额外库。材料授权见 [SOURCES.md](prompt/SOURCES.md)。
