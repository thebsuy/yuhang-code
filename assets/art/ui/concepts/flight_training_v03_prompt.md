# 《余航》驾驶训练概念图 v0.3

[查看概念图](flight_training_v03.png) · [驾驶训练方案](../../../../docs/FLIGHT_TRAINING.md)

使用 Codex 内置 ImageGen（`image_gen.imagegen`）生成一张不透明的静态界面概念图。参考图按以下顺序通过 `referenced_image_paths` 传入。

1. [运输舰](../../ships/cargo_hauler.png)提供舰体造型、配色和双喷管位置。
2. [星区图集](../../sector/sites.png)左下角的潮汐星提供海洋、岛屿与云层参考。
3. [深空背景](../sector_background.png)提供星空、星尘与照明参考。

## 实际提示词

```text
Use case: ui-mockup
Create exactly ONE polished 16:9 landscape 2048 × 1152 full-screen in-game image for the original Chinese PC game 《余航》, showing normal piloting in an orbital flight training area. Full bleed. A real, high-resolution, art-directed game screen with a beautiful quiet sci-fi exterior and a razor-sharp, readable simplified Chinese flight HUD. No poster, collage, device frame, title card, annotations or alternative views.

ART REFERENCES AND COMPOSITION
Image 1 is the literal ship reference. Preserve this same ivory industrial freighter, including the dark angular bridge glazing, saffron stripe, three slate rectangular cargo lids in a row, cream outriggers, and two dark rear engine pods. Rotate exactly 90 degrees counterclockwise from image 1. Strict orthographic dorsal view, vertical symmetry axis. Nose and bridge at twelve o'clock, directly UP the screen. The two engines point straight DOWN at six o'clock. In the middle of the playable area, ship centered at 50% of image width and 43% of height. Its hull occupies about 29% of screen HEIGHT, preserving the original proportions. Exactly TWO equal short luminous tapered blue-white exhaust plumes emit downward from the two visible rear nozzles. Short graceful cyan feathering into space. Leave a conspicuous gap of dark open space between the two plume tips and the instruments below. No extra thrusters, no side jets. One ship only.

Image 2 is an atlas. Extract ONLY its lower-left blue ocean planet, 潮汐星. Place its majestic curved horizon in the upper-right quadrant, cropped by the top edge, just to the left of the little radar. Delicate luminous atmospheric rim on the sunlit side, deep turquoise island chains, thin spiral cloud systems, a realistically dark night side. Keep the bright planetary rim clear of radar lettering. Omit all three other objects in the atlas.
Image 3 is the full-screen background and lighting reference. Ink-blue deep space with sparse tiny sharp stars, atmospheric indigo and petrol-blue dust filaments across the distance. Quiet dark foreground, generous open navigation space ahead of the ship. A few tiny dust specks for depth. Detailed painterly realism, controlled highlights. No speed lines, no starbursts, no extra objects. No tilted perspective or cockpit window.

USER INTERFACE
The only overlays are these three elements. Clear typeset simplified Chinese, luminous ice-white lettering and fine cyan accents on dark translucent midnight blue. Use precise alignment, polished technical icons, uncluttered spacing and very restrained glow. No tiny fake writing or invented telemetry.

1. Upper left, compact unobtrusive training guide, a fine cyan vertical accent and small outlined keycaps. Exact lines, with each key in its own keycap:
“驾驶训练”
“加速至 100”
“W 加速    S 减速”
“A 左转    D 右转”
“Esc 暂停”

2. Upper right, small fully visible ROUND radar, diameter about 21% of screen height, safely inset from both edges. Dark translucent face, concentric distance rings, subtle ticks, a tiny white triangular own-ship marker centered and pointing straight up. A wide cyan translucent 150-degree forward fan opening UP, from 9:30 to 2:30, symmetrical about twelve o'clock. Only the upper sector illuminated. Rear 210 degrees unlit. Two tiny distant beacon dots inside this fan. Exact two captions immediately underneath:
“150°   1500 U”
“Tab 展开地图”
Keep the map closed. No radar cone over the main playfield.

3. At bottom center, a single beautifully coherent three-part holographic flight dashboard spanning about 70% of screen width and the bottom 20% of height, margins on both sides. The three slim floating instrument surfaces have delicately chamfered edges, dark transparent glass, hairline turquoise contours, fine etched calibration marks and faint volumetric light cast UP from three slender cyan projection strips along the bottom. Subtle cool light falloff, practical instrument-grade precision, compact highly legible text. No bulky metal cockpit surround. Balanced left and right wings frame the brighter, slightly higher central gauge.
Left wing: small freighter silhouette icon and “舷灯号”, four compact statuses “船体 —” “引擎 —” “能源 —” “护盾 —”.
Center: elegant graduated arc speedometer from 0 to 100 with cyan fill reaching 65 percent. Large crisp luminous white digits “065” are the visual anchor, labeled “航速”. Smaller readouts “航向 000°” and “巡航”, and a slim cyan segmented indicator labeled “推力”.
Right wing: three aligned rows with small matching outline icons, exact text “武器  未安装” “弹药  —” “雷达  在线”.
Do not print the quotation marks or game title. No other panels, page borders, menus, portraits, crosshairs, logos, watermarks, pixel art or wireframes.
```
