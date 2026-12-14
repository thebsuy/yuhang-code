# 余航

《余航》是一款以飞船内部经营和星际航行为核心的开放世界游戏。玩家在甲板上安排船员、维护设备和改装飞船，在星图上自由选择航线。每颗未知星球都可以从轨道扫描地质信息。玩家可派遣小队寻找当地资源，并在部分宜居星球的人类居住遗迹中找回技术资料。探索通过通讯事件和返舰报告呈现，游戏不设可操作的地表地图或殖民地建造玩法。

当前阶段是 Godot 4.8 工程骨架。启动后可查看带星尘和飞船动效的主菜单。从「新航行」进入原型，可查看样例内容校验和已加载的物品、模块、地点与航线。 [游戏策划书 v0.5](https://chatgpt.com/space/page_2eefb505f1788191888e2bf6e24ade51)

## 打开工程

在 Godot 4.8 标准版项目管理器中导入 `project.godot`。等待首次导入完成，再按 **F5** 启动。

新聊天从 [AGENTS.md](AGENTS.md) 和 [项目记录](docs/PROJECT.md) 接手。项目记录包含当前可运行功能、已经确定的技术路线及下一项验收。

从工程根目录运行以下命令，检查 Godot 导入、内容定义和无界面启动。默认使用 `../godot/` 中的便携版。引擎放在别处时，可传入 `-GodotExecutable` 指定控制台程序的路径。

```powershell
.\tools\check_project.ps1
```

样例通过时应显示 `item: 1`、`module: 1`、`location: 2` 和 `route: 1`。校验出错时，命令返回非零退出码并列出有问题的文件和字段。

## 工程目录

| 目录 | 用途 |
| --- | --- |
| `data/definitions/` | 带类型的 GDScript 内容结构 |
| `data/` 下各分类目录 | 可编辑的 `.tres` 内容定义和共用内容注册表 |
| `game/` | `GameSession` 和当前会话的运行状态 |
| `simulation/` | 为航行、船员任务、库存、小队派遣、损管和舰战预留的规则目录 |
| `views/menu/` | 主菜单、银河动效与右侧飞船 |
| `views/app/` | 航行原型和内容检查场景 |
| `views/sector/`、`views/deck/`、`views/combat/` | 为星图（含行星派遣面板）、甲板和舰战预留的视图目录 |
| `views/surface/` | 旧方案留下的空目录，当前规划不使用 |
| `assets/art/`、`assets/audio/` | 图片与声音素材 |
| `localization/` | 用于显示的名称和描述 |
| `tools/` | 无界面的工程检查与内容校验 |

## 内容分类

| 目录 | 内容 |
| --- | --- |
| `data/items/` | 货舱可存放的物品，例如燃料、备件和改装材料 |
| `data/modules/` | 可安装的设备，例如推进器和供电设备 |
| `data/locations/`、`data/routes/` | 地点与航线 |
| `data/recipes/`、`data/ships/` | 配方和舰体定义的预留目录 |
| `data/crew/`、`data/jobs/` | 船员模板和工作定义的预留目录 |
| `data/events/`、`data/loot/`、`data/balance/` | 事件、掉落表和通用平衡参数的预留目录 |

创建新物品时，可在 Godot 资源面板新建 `ItemDefinition`，保存到 `data/items/`，并设置唯一的 `item.xxx` ID。物品的显示名称写入 `localization/zh_CN.po`，在定义中填入对应的 `name_key`。模块、地点与航线分别使用 `module.xxx`、`location.xxx`、`route.xxx` 前缀。注册表自动扫描这四个已接入的分类，并检查重复 ID、数值范围和航线端点引用。

`.tres` 中保存基价、质量和最大耐久等定义值，运行时共享读取。当前库存与实际损伤属于会话状态。将来需要持久化的会话数据会由存档层写入 `user://saves/`，后期内容编辑器可复用同一套定义与校验。
