# 光标与武器编组参考

**问题**　望潮号如何让玩家看清当前指针状态和左右舷的编组关系？

**结论**　用高对比轮廓区分光标与背景。将武器归属和组内模式分开显示，切换后在驾驶仪表上同步标记当前组。

## 本机资料核对

2026-12-14 查阅。按[汉化包版本文件](file:///D:/Starsector/starsector-core/localization_version.json)，中文包 1.0.0 适配 0.97a-RC11。未运行原游戏，无法确认当前玩家的按键设置或所有界面细节。

- [教学预设](file:///D:/Starsector/starsector-core/data/variants/hammerhead/hammerhead_Tutorial.variant)按组保存槽位、自动开火标记和模式。模式有 LINKED 和 ALTERNATING。
- [加载提示](file:///D:/Starsector/starsector-core/data/strings/tips.json)第 20 行提到 Shift 加单击可合并同类。[界面文本](file:///D:/Starsector/starsector-core/data/strings/strings.json)第 304～306 行提供装配变化后的编组提醒。
- [冷色光标](file:///D:/Starsector/starsector-core/graphics/cursors/cursor_blue_2x.png)和[暖色光标](file:///D:/Starsector/starsector-core/graphics/cursors/cursor_red_2x.png)都有暗色轮廓和朝左上方的尖端。[状态栏底图](file:///D:/Starsector/starsector-core/graphics/hud/weapon_status_bg.png)使用细边框和小方格。

## 《余航》设计建议

菜单使用原创青色指针，进入训练区域后换成中心留空的准星。左右舷各占一行，列头标组号，选中格同时显示亮色和记号。两侧在同一组时开放齐射和交替选择，分组后允许数字键切换。保留滚轮缩放与原默认交替节奏。以上为适配望潮号的建议，未导入原作素材。
