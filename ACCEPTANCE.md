# 参考工程的可执行验收

在包根目录执行。引擎参数使用 `--headless`，不打开编辑器。正向套件期望退出码 0、无脚本错误且输出各自的最终计数。只看到引擎启动横幅不足以证明通过。验证器只对随附版本的内部接口有约束，采用其他架构的答卷请按 [外部试玩量表](PLAYTEST.md) 验收，不应强制重命名其内部类或字段。

## Windows 一次核验

把变量设为 Godot 4.5.1 控制台程序的实际路径。如命令已在 PATH，可用其命令名。

```powershell
$engine = 'Godot_v4.5.1-stable_win64_console.exe'
./verify.ps1 -Godot $engine
```

如需同时执行故障注入，给出包外的全新目录。脚本会在那里保留十一份刻意有错的副本供检查，不会覆盖原工程，也不会自动删除目录。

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
godot --headless --path reference --script res://checks/offer.gd
godot --headless --path reference --script res://checks/gates.gd
godot --headless --path reference --script res://checks/diversity.gd
```

| 需求 | 核查方法 | 达标条件 |
|---|---|---|
| R1 地图和初始状态 | 两次冷启动、共享文件比对、rules 与 play | 起始工程可独立运行。双方的地图、绘图、棋盘、场景入口文件一致，起始工程没有 mail.gd 和答案测试。空白存档从第一关 5 票开始 |
| R2 飞行 | play 发送真实 Godot 鼠标、按键和自动重复事件。graph 对每个样本试四个方向 | 同行点击停在正确目标，斜向和重复事件不计步。无效输入不会改变位置、票数、历史 |
| R3 顺序与投递 | rules 重放第二、三关和第一关回访。graph 比对每个端点 | 提前经过、已经采集的花不会截停。集齐前蜂巢可穿过，集齐后到达即成功 |
| R4 风叶 | 第四关首个左方向输入以及构造的循环风场 | 起点 (6,0) 经 (0,0) 到 (0,4)，经过 10 格只减 1 票。封闭风环无位移、无扣票 |
| R5 成功与失败 | 十六条参考路线、第一关交替上下飞行五次、第六至十六关零余票 | 成功十六次，第一关无邮戳用完五票失败。终局移动无效。最后一票投递优先于失败 |
| R6 历史与过关 | 逐步撤回、结果页撤销、重开、跨关和通关回环 | 恢复位置、邮票、邮戳及路线。跨关清空历史，不能提前过关 |
| R7 提示 | 由独立状态图计算最少剩余飞行数，逐一执行提示 | 可达时长度最短且能投递。不可达或预算不足时不编造路线。提示与预览不改位置、邮票和撤销历史 |
| R8 离线交付 | 图形启动、素材目录检查及 [来源说明](prompt/SOURCES.md) | 无仓库外资源路径、在线请求、外部账号、专有插件、第三方素材文件和真实数据 |
| R9 触发条件 | offer 测试独立失败计数、撤销及送达后直接按 R | 第三次失败才弹窗，送达当步清零 |
| R10 补票 | offer 测试原地续飞、重新起飞、拒领与十六关额外路线 | 仅多一票，撤销不能重复领取，最后一票送达算成功 |
| R11 撤销限额 | rules、offer 和 play | 键盘、鼠标、失败、送达、弹窗均使用同一额度。原地补票不刷新额度 |
| R12 蓝门 | gates 和 graph | 双向门、堵出口、多次穿门、循环拒绝，轨迹连续段和落点正确 |
| R13 风向钟 | gates 和 preview | 四种初始风向在 0 到 4 个邮戳时都正确。撤销恢复，绿叶不变 |
| R14 章节与奖励 | play、offer、preview | 跨篇切换、16 关回环、无辅助金邮戳和重玩保留最佳成绩 |
| R15 双语 | play、offer 和 preview | 有中文字体时两种语言均可完成全部关卡 |
| R16 多解 | diversity、图形回放和独立求解 | 进阶 13 条、大师 11 条，共 24 条不同的原票额走法。重复路线不累计。给出提示时优先找到未收集分支 |
| R17 存档 | save.gd 跨五个 Godot 进程读写独立文件 | 全关成绩、走法、金邮戳、未完局及语言恢复。故意截断一份测试数据后可回读并修复 |

## 实测与边界

- verify.ps1 会启动五个独立进程验证存档，分别检查 83、51、52、51、53 项。测试编号由脚本随机生成，末步清理两份临时文件。其余自动脚本默认不读写玩家存档。截图测试同样分配独立存档。


- diversity.gd 实际输入所有最短方向序列，重新创建场景再逐步请求提示以走完所有未收集分支。通过 448 / 448 项。游戏运行时从地图推导不同走法，不读取验收用方向串。

- gates.gd 对手写的小地图进行 99 项独立检查，包括进出门各方向、循环、变向、投递及撤销。

- offer.gd 用模拟输入对十六关测试撤销和补票。含中文字体环境本次通过 919 项。

- `rules.gd` 通过 640 / 640 个断言，覆盖完整路线、越界、错误顺序、风向、撤销、胜负及终局锁定。
- `graph.gd` 按一条最短前缀到达每个可决策的「位置 × 已盖章数量」组合，共 655 个起始样本，逐一检查四方向共 2620 个转移，含 1093 个无效动作。445 个起始样本在当前余票内无法投递。未将同一状态的所有不同历史重复计数。
- `play.gd` 向场景的 Viewport 推送输入事件，未直接调用移动或切关接口。含中文切换时通过 47 / 47 项，无中文字体时跳过两项语言检查。此为程序构造的输入事件，不是人工玩家反馈。
- [独立预期生成器](author/expect.py) 使用一维格号和反向广度优先搜索，只读发题地图，不导入 Godot 答案代码。可选执行 `python author/expect.py` 比对现有表，期望 `MATCH expected.json`。表格及校验程序都不参与正常游戏。
- `checks/preview.gd` 是离线截图工具。在有中英文字体与图形界面的会话中运行 `godot --path reference --resolution 1360x820 --script res://checks/preview.gd -- /absolute/output/folder`。目录需已存在，同名预览文件会被覆盖。

## 十一项反例

出包时每项由独立副本重放。要求检查器实际报告规则失败且退出码为 1。语法错误、运行时错误或缺失文件不能算作检出。

| 注入故障 | 检出证据 |
|---|---|
| 最后一票到达却判失败 | rules 报第六至第十六关交付失败 |
| 忽略风叶 | graph 报第四关最短提示距离不符 |
| 任意编号都能盖章 | graph 报第一关 RLR 落点或邮戳不符 |
| 撤销总是清空全部邮戳 | play 报投递后撤销错误 |
| 斜向点击也会起飞 | play 报斜向输入错误 |
| 提示多允许一枚邮票 | graph 报第一关 RDL 之后的最短解距离不符 |
| 禁用传送门 | gates 报轨迹没有包含入口与出口 |
| 橙色风叶不再转向 | gates 报一枚章时橙叶指向错误 |
| 撤销不减次数 | rules 报额度不符 |
| 搜索时丢弃同深度汇合分支 | diversity 报第九关走法数量错误 |
| 提示不再优先未收集路线 | diversity 报重玩时提示重复 |
