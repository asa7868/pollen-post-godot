# 参考工程的可执行验收

在包根目录执行。引擎参数使用 `--headless`，不打开编辑器。正向套件期望退出码 0、无脚本错误且输出各自的最终计数。只看到引擎启动横幅不足以证明通过。验证器只对随附版本的内部接口有约束，采用其他架构的答卷请按 [外部试玩量表](PLAYTEST.md) 验收，不应强制重命名其内部类或字段。

## Windows 一次核验

把变量设为 Godot 4.5.1 控制台程序的实际路径。如命令已在 PATH，可用其命令名。

```powershell
$engine = 'Godot_v4.5.1-stable_win64_console.exe'
./verify.ps1 -Godot $engine
```

如需同时执行故障注入，给出包外的全新目录。脚本会在那里保留六份刻意有错的副本供检查，不会覆盖原工程，也不会自动删除目录。

```powershell
$target = Join-Path (Get-Location) ('../pollen-negatives-' + [guid]::NewGuid().ToString('N'))
./verify.ps1 -Godot $engine -MutationsAt $target
```

## 只依赖 Godot 的命令

```sh
godot --headless --path prompt/starter --quit-after 3
godot --headless --path reference --quit-after 3
godot --headless --path reference --script res://checks/rules.gd
godot --headless --path reference --script res://checks/graph.gd
godot --headless --path reference --script res://checks/play.gd
```

| 需求 | 核查方法 | 达标条件 |
|---|---|---|
| R1 地图和初始状态 | 两次冷启动、共享文件比对、rules 与 play | 起始工程可独立运行。双方的地图、绘图、棋盘、场景入口文件一致，起始工程没有 mail.gd 和答案测试。成品从第一关 6 票开始 |
| R2 飞行 | play 发送真实 Godot 鼠标、按键和自动重复事件。graph 对每个样本试四个方向 | 同行点击停在正确目标，斜向和重复事件不计步。无效输入不会改变位置、票数、历史 |
| R3 顺序与投递 | rules 重放第二、三关和第一关回访。graph 比对每个端点 | 提前经过、已经采集的花不会截停。集齐前蜂巢可穿过，集齐后到达即成功 |
| R4 风叶 | 第四关首个左方向输入以及构造的循环风场 | 起点 (6,0) 经 (0,0) 到 (0,4)，经过 10 格只减 1 票。封闭风环无位移、无扣票 |
| R5 成功与失败 | 八条参考路线、第一关上下往返、最后一关零余票 | 成功八次，第一关无邮戳走完六票失败。终局移动无效。最后一票投递优先于失败 |
| R6 历史与过关 | 逐步撤回、结果页撤销、重开、跨关和通关回环 | 恢复位置、邮票、邮戳及路线。跨关清空历史，不能提前过关 |
| R7 提示 | 由独立状态图计算最少剩余飞行数，逐一执行提示 | 可达时长度最短且能投递。不可达或预算不足时不编造路线。提示与预览不改变记录 |
| R8 离线交付 | 图形启动、素材目录检查及 [来源说明](prompt/SOURCES.md) | 无仓库外资源路径、在线请求、外部账号、专有插件、第三方素材文件和真实数据 |

## 实测与边界

- `rules.gd` 通过 298 / 298 个断言，覆盖完整路线、越界、错误顺序、风向、撤销、胜负及终局锁定。
- `graph.gd` 按一条最短前缀到达每个可决策的「位置 × 已盖章数量」组合，共 245 个起始样本，逐一检查四方向共 980 个转移，含 434 个无效动作。139 个起始样本在当前余票内无法投递。未将同一状态的所有不同历史重复计数。
- `play.gd` 向场景的 Viewport 推送输入事件，未直接调用移动或切关接口。含中文切换时通过 26 / 26 项，无中文字体时跳过两项语言检查。此为程序构造的输入事件，不是人工玩家反馈。
- [独立预期生成器](author/expect.py) 使用一维格号和反向广度优先搜索，只读发题地图，不导入 Godot 答案代码。可选执行 `python author/expect.py` 比对现有表，期望 `MATCH expected.json`。表格及校验程序都不参与正常游戏。
- `checks/preview.gd` 是离线截图工具。在有图形界面的会话中运行 `godot --path reference --resolution 1360x820 --script res://checks/preview.gd -- /absolute/output/folder`。目录需已存在，同名预览文件会被覆盖。

## 六项反例

出包时每项由独立副本重放。要求检查器实际报告规则失败且退出码为 1。语法错误、运行时错误或缺失文件不能算作检出。

| 注入故障 | 检出证据 |
|---|---|
| 最后一票到达却判失败 | rules 报第八关交付失败 |
| 忽略风叶 | graph 报第四关最短提示距离不符 |
| 任意编号都能盖章 | graph 报第一关 RLR 落点或邮戳不符 |
| 撤销总是清空全部邮戳 | play 报投递后撤销错误 |
| 斜向点击也会起飞 | play 报斜向输入错误 |
| 提示多允许一枚邮票 | graph 报第一关 RUDL 之后的最短解距离不符 |
