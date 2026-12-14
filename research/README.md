# 《余航》研究资料

每项研究先写明要回答的**问题**和**结论**，再附上**原始出处链接、查阅日期和适用版本**。将来源可核实的**事实**与针对《余航》的**建议**分开写，标明尚未核实的部分。已确认的项目决定见[项目记录](../docs/PROJECT.md)。

## Godot 4.8 官方文档（2026-12-13 核对）

- [输入与动作映射（Input）](https://docs.godotengine.org/en/4.8/classes/class_input.html) · 如何绑定 WASD？项目设置中的 Input Map 可以将按键绑定到自定义动作。
- [暂停与处理模式（Pausing games and process mode）](https://docs.godotengine.org/en/4.8/tutorials/scripting/pausing_games.html) · 暂停时菜单如何响应操作？菜单根节点设为 `When Paused` 后，它和继承该模式的子节点仅在场景树暂停时处理输入。
