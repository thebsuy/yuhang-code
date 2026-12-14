# 《余航》驾驶训练 v0.3 · 全息仪表与雷达精修

[查看精修概念图](flight_training_v03_hud2.png) · [查看原图](flight_training_v03.png)

使用 Codex 内置 ImageGen（`image_gen.imagegen`）编辑静态概念图。通过 `referenced_image_paths` 仅传入同目录的 `flight_training_v03.png` 作为编辑底图，`transparent_background` 设为 `false`。精修图另存，原图保留。

## 实际提示词

```text
Use case: precise-object-edit
Image 1 is the exact edit target. Retouch only TWO interface regions in this Chinese 16:9 PC game screenshot: the three-part flight dashboard at the very bottom, and the circular radar at upper right. Create one polished full-bleed landscape game screenshot. Preserve the same canvas, field of view and composition.

LOCK ALL OTHER PIXELS. The artwork is already approved. Keep the identical ivory freighter, same scale and position (center x=50%, nose y=8.5%, rear nozzles y=63%, hull 54% of screen height), up-facing orientation, three cargo lids, twin short equal blue exhaust plumes, exact dark gap above the dashboard. Keep the ocean planet, clouds, starfield, lighting and far nebula exactly as supplied. Preserve the entire upper-left Chinese training prompt, keycaps and lettering untouched. No zoom, new objects, recropping or framing.

EDIT 1 — Give the bottom instrumentation a genuinely different, sophisticated projected-light design. Preserve the current 3-part layout and information hierarchy in the bottom quarter of the image. Replace the three flat outlined plates with luminous volumetric holograms hovering above THREE SMALL OPTICAL EMITTERS, one below each section. Make the projection unmistakable. At the very bottom put three tiny, refined, low-profile industrial projector modules of dark anodized titanium with luminous cyan slit lenses, subtle machine grooves and little stepped fins. Each emits a soft fan of finely striated blue light UPWARDS through a distinct air gap to its floating data surface. Show luminous shafts spreading out from each emitter to the underside of the information, like light in clear mist. Include the emitters completely inside the frame. No continuous physical console. The isolated little emitter bases should be much narrower than the projected displays.

Build the dashboard as three harmonized translucent blue-cyan glasslike layers of light, gracefully curving in a shallow wraparound arc. Left and right wings angle slightly inward to flank the higher central dial. Thin illuminated bevels, subtle depth-separated planes, transparent micro-grid, scattered points of starlight showing through the deep blue shadow areas, delicate scanline texture, selective bright ice-blue glints on calibrated ticks. No bloom over text. Aim for crisp, legible, high-end cockpit instrumentation with an elegant sense of depth and functional craft. Keep the spacing quiet, with no extra text.

Centerpiece: a floating freestanding speed arc with a dimensional inner band of precise luminous turquoise segments, a separate outer track of fine radial ticks and distinct white numerals in increasing order “0 10 20 30 40 50 60 70 80 90 100”. The lit portion reaches 65. Large brilliant white “065” below the arc, labeled “航速”. Keep “航向 000°”, “巡航”, “推力” and the segmented thrust meter. Keep the same left ship blueprint icon, “舷灯号”, “船体 —”, “引擎 —”, “能源 —”, “护盾 —”. Preserve the right three neat icon rows “武器  未安装”, “弹药  —”, “雷达  在线”. Use the original clear simplified Chinese lettering and exact values. Do not print quotation marks.

EDIT 2 — Rework the small round upper-right radar within its SAME position and size. Keep a perfectly circular dark translucent face. Add two precise hairline cyan outer rims, carefully spaced major and minor bearing ticks, crisp concentric range rings, faint fine radial guides. Keep the white triangular center marker pointing straight up, the two aqua contact dots in the same places, the forward-facing 150° fan lit above and rear blind area dark. Feature ONE slender luminous turquoise scanning ray extending from the center toward one o'clock WITHIN the fan, trailing a narrow, soft, fading wedge of light behind it to show the sweep in this still frame. Keep “150°   1500 U” and the “Tab” keycap followed by “展开地图” clearly legible below, no additional labels.

Restrained premium hard sci-fi art direction. Only the new lower instruments and radar should change. No new windows, no cockpit frame, no full-screen tactical map, no decorative nonsense text, no additional interface, exhausts, ships, title, watermark or captions.
```
