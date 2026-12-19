# 《余航》美术资源入口

新绘、改图和概念探索先用 Inkscape，确实无法完成时才用 GPT 生图。详见[绘图工具顺序](art/README.md#绘图工具顺序)。 

 沿用原创俯视工业科幻风格。舰船和设备靠轮廓辨识，船员靠制服色块区分岗位。界面用深蓝底、青色状态线和琥珀色警告。分层规格与生成记录见[美术说明](art/README.md)。

| 目录 | 内容与使用状态 |
| --- | --- |
| [art/ui/](art/ui/) | [主菜单](../views/menu/main_menu.tscn)的俯瞰银河、星尘动效和主题已实测。星空与侧视银河用于内容检查。 |
| [art/ships/](art/ships/) | 运输舰和巡逻舰已用于主菜单。[战列舰「镇澜号」](art/README.md#战列舰镇澜号)含独立船体、三种空座和组合图，可在独立场景里对照舷灯号。 |
| [art/crew/](art/crew/) | [分层部件](art/crew/crew_parts.svg)已接入[船员模型](../views/deck/crew_rig.tscn)，待在甲板实测。四种整身站姿仅供参考或占位。 |
| [art/interior/](art/interior/) | 甲板物件与舱内设备共两套图集，已切出 8 个 `.tres`，待在甲板实测。 |
| [art/sector/](art/sector/) | [星区图集](art/sector/sites.png)已切出 4 个地点，待接入星图。 |
| [audio/](audio/) | 预留目录，暂无音频。 |

美术设计将新素材放入 `assets/art/` 对应子目录，交付时说明相对路径、用途、尺寸及必要的切片、锚点或动效参数。主代理负责场景接入和实机验收，进度见[项目记录](../docs/PROJECT.md)。
