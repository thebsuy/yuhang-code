# 《余航》基础美术资源

## 绘图工具顺序

1. 新绘、改图、概念探索和动效素材都先实际调用 Inkscape。可编写可编辑的 SVG，再用 Inkscape 渲染样稿，按目标尺寸检查构图、风格、透明度和细节。
2. 样稿不合格时先调整母版并重新导出。若命令不可用，先检查安装路径。本机可直接调用 `D:\vibe project\Inkscape\bin\inkscape.com`。
3. 只有排查后仍无法运行，或修改后仍达不到具体美术要求时，才对无法完成的部分使用 GPT 生图（ImageGen）。交付时说明尝试过什么、哪里未达标及哪些部分用了 GPT。历史提示词也遵循此顺序。

## 视觉风格与资源

舰船和设备采用俯视工业科幻风格。民用舰用浅色装甲和方正货舱识别，巡逻舰用炭黑装甲、锈红分区和分叉舰首识别。船员以制服颜色和轮廓区分岗位。UI 使用深蓝面板、青色状态线和琥珀警告色。

| 目录 | 可用资源 | 使用方式 |
| --- | --- | --- |
| `ships/` | 运输舰 `cargo_hauler.png`、巡逻舰 `patrol_ship.png` | 两张透明贴图均为 1774 × 887，舰首朝右。可作为战斗场景的 `Sprite2D` 纹理。 |
| [`ships/breakwater/`](ships/breakwater/) | 战列舰「镇澜号」与 13 个空置武器安装位 | 3840 × 1920，舰首朝右。用于[独立预览](../../views/ships/breakwater_preview.tscn)，未加入驾驶训练。 |
| `effects/` | [引擎尾焰](effects/engine_plume.gdshader)、[喷管偏转](effects/nozzle_gimbal.gdshader) 和 [实机演示](effects/previews/engine_exhaust.mp4) | 巡航时两束尾焰轮廓稳定，内部明暗向后流动。预览录像不参与游戏导入。 |
| `crew/` | 驾驶员、工程师、医务员、安保员 | 四张 344 × 556 的整身站姿用作岗位配色参考、头像或原型占位。可换装的场景人物按下方分层规则制作。 |
| `interior/` | 甲板地板、气闸门、货箱、供电控制台 | 每个物件有独立的 `AtlasTexture`。甲板地板保留装甲板边线，可用于格子原型。 |
| `ui/` | 俯瞰主菜单底图 `overhead_menu_galaxy.png`、星尘着色器 `galaxy_flow.gdshader`、星空与侧视银河底图、Godot 主题 `yuhang_hud_theme.tres` | 主菜单全屏显示俯瞰银河，GPU 着色器驱动左侧旋臂中的星尘。运输舰和巡逻舰以单独的贴图在右侧掠过。 |

船员与舰内件共用各自的 1254 × 1254 PNG 图集。图片保留透明通道，各个 Godot 资源使用独立取样矩形方便复用。启动工程后按 **F5** 查看主菜单，从「新航行」进入内容检查。

## 战列舰「镇澜号」

「镇澜号」为美术暂名。用 Inkscape 绘制的[三种回转座](ships/breakwater/previews/parts.png)均采用钛金属卡槽，分段导轨和卡舌嵌在压边下方，槽底内凹。三种座的长宽均为初版的一半。回转座支持武器转向，具体射界由装配的武器和所在位置决定，圆形外圈不代表 360° 射界。

两座大型槽并排布置在舰桥前方，舰艏中槽位于两条火线之间。两肩中槽与舷侧小槽错开，给主副炮预留向前的射线。

打开[独立预览](../../views/ships/breakwater_preview.tscn)按 F6。按 1 看[整舰](ships/breakwater/previews/ship.png)，2 看[槽位编号](ships/breakwater/previews/mounts.png)，3 [与舷灯号同倍率对照](ships/breakwater/previews/scale.png)。Tab 依次切换，Esc 退出。按 50% 不透明度取轮廓，镇澜号为 3706 × 1807 像素，舷灯号为 1685 × 757 像素。

| 透明贴图 | 画布 | 放置位置 |
| --- | --- | --- |
| [大型](ships/breakwater/mount_large.png) | 216 × 216 | L1、L2 在前甲板，左右并列 |
| [中型](ships/breakwater/mount_medium.png) | 128 × 128 | M1 在舰艏中线，M2、M3 在舰桥两肩 |
| [小型](ships/breakwater/mount_small.png) | 72 × 72 | S1 至 S8 从艏至艉分四对，每对单号在图上方 |

- [分层场景](../../views/ships/breakwater.tscn)以[船体](ships/breakwater/hull.png)为根节点，原点在图心。每个 `Mounts` 子节点的位置是相对图片左上角的中心像素坐标，向右为正 X，向下为正 Y。[回转座](../../views/ships/traversing_mount.tscn)的贴图保持固定。将武器挂在对应的 `Pivot` 下，例如 `Mounts/L1/Pivot`，让武器绕槽心转动。
- [整舰 PNG](ships/breakwater/battleship.png)已含全部空座，直接用于静态展示。要编辑图层，打开 [Inkscape 母版](ships/breakwater/source/battleship.svg)。隐藏「钛制回转座」图层可单看完整甲板。
- 四支舰艉喷管都朝左。主喷口中心在 (88, 742)、(88, 1178)，外侧喷口在 (296, 457)、(296, 1463)。独立预览不产生尾焰。

## 引擎尾焰

[运输舰](ships/cargo_hauler.png)和[巡逻舰](ships/patrol_ship.png)都只有舰尾两支喷管，每支对应一个尾焰挂点。减速时两束尾焰同步收短、变暗。转向时两支喷管同向微转，尾焰随喷口转动并保持等长。现有预览上限为 5°，[驾驶训练方案](../../docs/FLIGHT_TRAINING.md)指定上限为 10°。两舰均无反推或侧喷尾焰。

**新舰只在原图清晰可见的真实喷口上挂接尾焰。** 以原图左上角为坐标原点，逐一核对喷口位置与朝向。不得为表现减速、转向等动作在没有喷口的位置添加喷流。

单独打开[引擎预览](../../views/ships/engine_preview.tscn)按 F6 可观看自动演示。W 前进，S 减速后倒车，A / D 转向，空格暂停，Tab 切船，C 自动减速至停稳，R 切换演示与手动。

[自动停车实机录像](ui/concepts/auto_stop.mp4)展示两艘船的固定尾焰。运输舰使用星核，巡逻舰使用极光。配色跟随舰型，菜单过场、驾驶和预览共用同一规则。双焰长度与当前航速的绝对值成正比，加速改变宽度和色温。单一[投影底座](ui/flight_emitter.svg)为 380×54，发光缝中心位于 (190, 9)，在 1480×310 的仪表区域中对应 (740, 259)。

将 [EngineExhaust](../../views/ships/engine_exhaust.gd) 挂在居中、舰首朝右的 `Sprite2D` 下的 `Node2D` 上。每步调用 `drive(dt, speed, acceleration, turn)`，传模拟秒数、归一化航速（0 至 1）、纵向推力与转向（−1 至 1，负值分别表示制动和左转）。暂停时停止调用或传零时间步。新舰型需登记贴图和挂点，否则隐藏喷流。

## 船员分层、伤势与动作

舰内人物采用简化的 2D 分层角色。首版共用一种体型和固定的关节位置。正常地图缩放下，先以约 40–48 像素的站立高度检查阅读效果。用发型、肤色、衣服色块和持有物区分船员，优先保持头、躯干和四肢的轮廓清楚。

### 身体和衣服

| 层 | 制作方式 |
| --- | --- |
| 身体 | 头、躯干、左臂、右臂、左腿、右腿各有一张基础贴图和一个固定关节。每只手设工具挂点。若要单独表现手或脚缺失，将手或脚画成对应肢体下的独立贴图。 |
| 服装 | 上衣分为衣身和两只袖子，裤子分为两条裤管。各件衣片挂在对应关节下，随身体一起转动和移动。服装定义记录适用部位、各方向贴图和遮挡范围，被覆盖的皮肤按范围隐藏。 |
| 伤势与义肢 | 绷带、破损衣片、收口袖管或机械臂作为部位贴图，由身体与治疗状态选择。详情面板按身体部位显示伤情。 |

服装新增时，沿用同一套体型、关节和动作，绘制新衣片即可。人物的身体状况和装备记录在运行状态里，角色场景根据这些数据选择外观。换装时切换相关贴图，保留角色当前动作进度。

### 损伤表现

- **轻伤与重伤。** 轻伤可在角色详情里查看。严重伤势用人物旁的小状态标记提示。受伤部位露出时可显示局部伤痕。包扎后的部位用浅色绷带，衣服遮盖的部位通过外层布片或详情面板反馈。
- **缺失一侧手臂或腿。** 隐藏对应肢体、衣袖或裤管，以及属于缺失部位的工具与鞋等附件。短袖口或收口贴图挂在仍存在的衣身或肢体上，清楚表现缺失后的轮廓。安装义肢时让义肢占用原关节。
- **动作能力。** 工作、持物与移动能力由游戏规则根据受伤部位、装备和义肢状态得出。有步行能力但步态受限时播放跛行。失去步行能力时按实际状态播放倒地或爬行。

### 朝向和动作

用 Godot `Node2D` 放置关节和挂点，用 `Sprite2D` 绘制身体及衣片，用 `AnimationPlayer` 改变关节的位置或旋转。前面和背面分别准备底稿，两侧可以共用对称的侧面底稿。每个方向维护部位的前后层级，左右部位 ID 始终以角色自己的身体为准。转身时，近侧和远侧可以交换绘制顺序，受伤部位与义肢跟随原来的身体 ID。 [Godot AnimationPlayer](https://docs.godotengine.org/en/4.8/tutorials/animation/introduction.html)

常用动作从待机、走路、搬运、操作设备开始。搬运时可以沿用走路的腿部节奏，上半身使用持物姿势。位置、速度、任务完成和资源消耗由模拟控制，动画跟随这些状态。缺肢、绷带和衣片的可见性由外观规则控制，动作轨道只驱动关节。

### 第一轮素材与验收

先制作一个朝下的分层底模、两件上衣、一张左臂绷带和一个缺臂时的短袖口变体，配待机与走路动作。依次验证走路时换衣、包扎后仍可走路、缺臂后袖管与工具正确隐藏。第一轮通过后再补转身、走路持物、跛行和倒地。补方向时用同一处左臂伤势验证正面、背面和两个侧向的显示，确认转身后仍对应同一条手臂。

## 2026-12-13 美术交接

新增 [船员部件](crew/crew_parts.svg) 为手绘矢量分层图集，配合 [CrewRig](../../views/deck/crew_rig.gd) 和 [CrewMotion](../../views/deck/crew_motion.gd) 使用。原整身站姿仍作参考。新增两张透明 PNG 由内置 ImageGen 生成，已用 AtlasTexture 划分，尚待接入实际视图。外部参考素材未采用。

### [interior/station_sheet.png](interior/station_sheet.png)

```text
Use case: stylized-concept. Asset type: square transparent PNG atlas of 4 distinct physical interior furnishings for the original game Yuhang, each asset isolated in its own quadrant of a strict 2x2 invisible grid. Four independent sprites, crisp orthographic directly overhead view, facing straight up, no perspective. Center each in its own quadrant, max 80% of the cell width/height, generous transparent margins and gutters. Top left: one chunky horizontal shallow U-shaped spaceship navigation desk, a curved row of bright cyan radar displays, small bronze switches, deep navy case with ivory corner plates, open to the bottom for a standing operator, no chair. Top right: one square compact ship engine core viewed from above, dark mechanical concentric armored rings and copper cooling pipes around a circular warm amber glowing center, turbine blades with worn bevels. Bottom left: one white medical treatment bed oriented horizontally, pale teal padded stretcher, aqua medical cross and folded restraint straps, medical monitor attached on upper edge. Bottom right: one horizontal cozy built-in crew sleeping bunk with off-white pillow on left, rust-orange folded blanket across right side and dark steel side panels. Functional industrial deep space salvage aesthetic, illustrated crisp cel-painted silhouettes with thick dark outlines, broad values, worn armor plating, subtle scuffs. Legible at 60 pixels. Only these four props. No surrounding floor or walls, no perspective, no shadows outside the object, no people, no labels, text, grid, borders or background, clean true transparent alpha outside each device.
```

### [sector/sites.png](sector/sites.png)

```text
Use case: stylized-concept. Production game art for Yuhang, an original atmospheric Chinese interstellar flight sim. Create a single square transparent RGBA sprite atlas. Exactly FOUR independent objects spaced in a strict invisible 2x2 grid, each centered in its quadrant, each filling 78 percent of its own cell with wide, perfectly clear alpha gutters. No environment. Top left: isolated magnificent deep-space civilian shipyard seen perfectly from above, a circular orbital dock with an irregular broken outer docking ring of chunky aged ivory armor panels around a detailed dark gray mechanical center, short radial arms, yellow safety stripes and pinprick teal runway lights. Top right: a spectacular weathered ochre and rust-orange mining planet, fully round no rings, eroded ridges and subtle surface strata, clouds of dust, luminous thin amber atmospheric edge against deep midnight shadow on lower right. Bottom left: lovely round cold blue ocean planet streaked with pale aqua islands and a luminous blue atmospheric rim and fine swirling white cloud systems, night side at lower right. Bottom right: a single remote relay outpost, angular compact weathered off-white and gunmetal truss habitat with two large battered copper solar wings stretching left and right, black industrial cooling fins, comms dish and tiny warm windows, top down. For all four objects, directional sunlight from upper left with rich deep occlusion, atmospheric and richly detailed realistic hand painted hard sci-fi concept art. Sharp strong silhouettes with broad contrast readable at 80 screen pixels, sophisticated grounded look, subtle hard-worn industrial details. Each silhouette complete including the dark side of each planet. Separate each subject with a generous fully transparent margin. True transparent background. No grid lines, no checkering, no environment, glow beyond silhouettes, distant stars, no text, no letters or numbers, no icons, no labels, no perspective on the two structures.
```

## 图像生成记录

以下既有 PNG 使用内置 ImageGen 生成。以下为各图片的生成提示词，供后续补做同系列素材时参考。

### overhead_menu_galaxy.png

原图是右上角已有冷蓝行星的俯瞰预览。以下为最终修订提示词。

```text
Use case: precise-object-edit and atmosphere refinement. Asset type: revised static 16:9 game menu backdrop for the original sci-fi game Yuhang. Image 1 is the exact edit target and overall composition reference. Retain the widescreen crop, same bright warm galactic nucleus cut off exactly at the far left edge, overhead (face-on) camera, overall dark ink-blue palette, upper-right planet position and scale, and generous usable menu space in the center. Change just three things. (1) Make the planet at the upper right a little brighter and easier to read: broaden its existing cool blue illuminated crescent slightly, raise the light on the lit side, reveal believable layered cloud bands and softly rim-lit atmosphere, and add a very faint reflected blue light to the night side so its round silhouette can just be read. Keep the same size and position, dark far side, no flare. (2) Sprinkle a modest natural field of individually tiny stars of varied size and white, cool blue, and pale gold intensity across the dark space, more near the upper and lower right and outer edges. A few brighter pinpoint stars, most faint; especially sparse through x=43%–62% for central text and no large graphic starbursts. (3) Refine the partial galaxy structure at left for more astronomical credibility, inspired by overhead multiwavelength images of grand design spiral galaxies. Within the existing left-side footprint show two principal partial arm arcs, winding continuously outward from the same off-screen left-edge nucleus like open logarithmic spirals, with distinct uneven spacing that opens toward the outside and a grittier thin dark dust lane interleaved inside each stellar band. Break up the smaller structure into star-forming knots and discontinuous dust filaments. Keep the light concentrated into a compact warm bulge and nonuniform stellar bands tapering into a diffuse outer disk. Suppress the impression of stacked parallel plasma waves or perfect concentric rings; the galaxy is a coherent, vast disk viewed from overhead and heavily cropped off to the left, NEVER show the whole disk. Maintain the original warm-left, cool-right contrast and the richly detailed but restrained cinematic astronomy style. Preserve dark clear space in the right middle and lower right for later moving ships. No ships, UI, text, labels, ornaments, watermarks, or border.
```

### edge_on_galaxy.png

风格参考为本项目的 `sector_background.png`。

```text
Use case: compositing. Asset type: standalone widescreen image plate for the LEFT ship-preview panel of the original sci-fi game Yuhang. Image 1 is the current game starfield and color reference. Keep its nearly-black blue atmosphere, quiet sparse miniature stars, fine astronomical texture, and restrained cinematic grade. Add ONE beautiful side-on galaxy as the foreground subject, seen almost perfectly edge-on like a real Milky Way analogue. The galaxy is a long thin lenticular disk spanning most of the frame left-to-right, softly tapered ends, a clearly brighter creamy ivory central bulge crossed by the unmistakable narrow near-black dust lane, subtle teal-to-indigo faint halo, complex fine wisps of star dust, slight upward tilt from left to right (about 9 degrees). True side profile: highlight the milky disc and bisection by dust lane, with no face-on pinwheel, no overhead spiral, no black hole, no giant purple explosions. Compose the disk centered horizontally at around 47% of the image width and around 32% of image height. Keep the lower 37% as dark quiet space, available for a separate freighter sprite. Dark navy vignette at all edges so plate reads as one part of an elegant industrial mission-control UI. Widescreen landscape approximately 3:2. Clean negative space, luminous but controlled core for high contrast at thumbnail size. Produce only the opaque deep-space art plate. No spacecraft, no cockpit, no planets, no UI border or dividers, no interface, no labels, no text, no logos, no hard noise.
```

### cargo_hauler.png

```text
Use case: stylized-concept. Asset type: production-ready 2D spacecraft sprite for Yuhang, an original PC colony survival and space tactics game. One grounded civilian frontier cargo hauler isolated on real transparent alpha. Perfect orthographic dorsal top-down view, nose points exactly right (+X), two flat dark engine pods at left. Broad central cargo spine with three readable removable dark blue-gray cargo lids, side service outriggers, compact ivory-armored cockpit ahead on the right, off-white ceramic hull plates with muted desaturated cyan mechanical markers and a single short worn amber identification stripe. Own angular silhouette with believable modular construction. Hand-painted 2D strategy-game rendering, practical late-industrial spacecraft, broad high-contrast material blocks and restrained detail legible down to 140px. Fairly flat overhead lighting; subtle localized metal wear and contact seams. Large centered sprite with comfortable alpha margins, landscape frame. No perspective, no text, no numbers, no symbol resembling an existing game faction, no engines trails or shadow outside hull, no background, no border.
```

### patrol_ship.png

```text
Use case: stylized-concept. Asset type: production-ready 2D hostile patrol ship sprite for Yuhang, an original PC space tactics game. Single light frontier patrol interceptor isolated on true transparent alpha. Orthographic dorsal top-down plan view, nose pointing exactly right (+X), exhausts to left, visually distinct tapered split-nose silhouette, two swept hard-edged outer armor strakes, gun barrels readable as small shapes inboard. Matte charcoal armor with oxide rust-red blocks and a couple muted cool metal accents. Hand-painted 2D tactics sprite, grounded industrial materials, controlled seam detail, broad shape reads at 120 pixels. Flat overhead light, tiny local edge wear. Centered in a landscape frame with transparent margins. No perspective, no text, no insignia, no bloom trails, no sprite shadow outside its outline, no scenery.
```

### crew_sheet.png

```text
Use case: stylized-concept. Asset type: 2×2 transparent atlas of four single-frame standing colonist sprites for Yuhang, an original spaceship colony game. Perfect square sheet divided into four equally sized invisible quadrants. EXACTLY one isolated full-body character per quadrant, centered at the quadrant's midpoint and well separated from every other sprite. All four same physical height (roughly 62% of their individual quadrant), same stance and overhead three-quarter camera aimed down, visible boot shapes, facing viewer/south, non-isometric with no diagonal body orientation. Readable at 44 game pixels. Top-left PILOT in deep marine-blue work flight jacket with small brass shoulder panels, brown skin, short cropped hair. Top-right ENGINEER in ochre industrial jacket and compact practical dark tool vest, black hair. Bottom-left MEDIC in off-white and teal utility suit, short silver hair. Bottom-right SECURITY crew in muted plum and charcoal padded utility uniform, compact squared silhouette. A coherent hand-painted style with simplified full-body proportions, dark material outlines, limited cool shadow palette, large expressive clothing color blocks and minimal face detail. Genuine transparent alpha everywhere outside each figure. No labels, borders, cell artwork, weapons, UI, cast shadows, overlapping objects, perspective floor, scenery, text.
```

### interior_sheet.png

```text
Use case: stylized-concept. Asset type: square 2×2 transparent palette of distinct orthographic top-down interior assets for the original 2D sci-fi survival videogame Yuhang. The four equally sized invisible cells each contain exactly one separate game asset centered with generous fully transparent gutters, no overlaps. Top left: one perfectly square flat slate-blue ship floor plate with subtle industrial seams, all edges aligned to image axes, shape clearly square. Top right: one modular horizontal airlock door assembly, thick navy-gray bulkhead frame, amber hazard markers and inset two-part steel shutter, readable as a single tile-width object viewed directly above. Bottom left: one square olive-beige cargo crate seen directly above with two chunky fasteners and a muted white stripe. Bottom right: one rectangular shipboard power console seen directly above, industrial charcoal base with one recessed cyan indicator and compact pipe fittings. Consistent hard edges, restrained hand-painted materials and clean dark outlines, ultra-readable at 32 to 64 game pixels. No text or numerals, no logos, no projection grid, no scene boxes, no room layout, no isometric rotation. Use real transparency, including the wide gutters and outer margins.
```

### sector_background.png

```text
Use case: stylized-concept. Asset type: widescreen raster starfield behind the playable editor-preview UI of Yuhang, a grounded industrial science-fiction game. Wide approximately 16:9 deep space backdrop, nearly black cool navy on the left where a Chinese UI sits, with a very soft sparse indigo and muted cyan interstellar dust structure on the right for an isolated spaceship sprite to be composited later. Sparse believable tiny quiet stars, understated detail, cool black-blue palette, slight astronomical grain. UI-safe low-contrast lighting across the entire image, subtle right side depth, no oversized bright shapes; subdued contrast, thoughtful negative space. Elegant hand-painted science-fiction environmental mood. No ship, no person, no bright planet disk, no UI marks, no text, no badge, no frame, no lens flare.
```
