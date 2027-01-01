# Fourth Facet · Lightcone

A special-relativistic observer lens for perspective `Camera3D` nodes. Tested with Godot 4.6.3. [Source and demo](https://github.com/Hronrad/godot-lightcone) · [中文说明](#加入现有项目)

## License

Copyright © 2027 Hronrad. This addon is distributed under the [Mozilla Public License 2.0](../LICENSE). [Source for version 0.1.2](https://github.com/Hronrad/godot-lightcone/tree/v0.1.2/addons/facet_lightcone).

## Quick start

Place `addons/facet_lightcone` under the project root. Enable **Fourth Facet · Lightcone** in **Project → Project Settings → Plugins**. Select the active perspective camera, use **Project → Tools → Attach Relativistic Lens**, then run the scene. The tool supports Undo. A stationary camera in Track mode shows the original scene.

Alternatively, add this to a camera script for a fixed 0.8c comparison. Use either the script or the editor action to avoid adding two lenses.

```gdscript
extends Camera3D

const Lens = preload("res://addons/facet_lightcone/relativistic_lens.gd")
var lens := Lens.new()

func _ready() -> void:
    add_child(lens)
    lens.motion = Lens.Motion.MANUAL
    lens.manual_beta = 0.8
    lens.world_direction = -global_basis.z
    lens.split = 0.5
```

## Motion and picking

- **Track** measures world displacement. Set `motion_source` to a vehicle or player to exclude camera bob. Call `reset_motion()` after teleporting.
- **Velocity** reads `world_velocity` in world units per second. Use the same units for `light_speed`. The default `proper_velocity` interprets the input as proper velocity u and uses β = u / √(c² + u²). Disable it for coordinate velocity v and β = v/c.
- **Manual** takes `manual_beta` between 0 and 0.9999 and a world-space `world_direction`. Looking around leaves the velocity intact.
- Call `project_observed_ray(pixel)` for a world-space ray direction. Start the ray at `get_camera_transform().origin`. `observed_pixel(world_point)` returns a logical viewport pixel for the moving view or `Vector2.INF` behind the camera. Check viewport bounds separately. `doppler_at(pixel)` returns the frequency ratio. The lens updates at process priority 500. Use a later priority for dependent HUDs.

## Rendering

`split` keeps the original image on the left. `capture_mask` intersects the camera cull mask. Use a separate overlay for a cockpit or HUD. `captures` and `projection_mode` report current sampling cost. The lens skips captures at rest. A wide view may require six faces plus one rear detail capture. Lower `face_resolution` or turn off `rear_detail` to save work.

This is an observer transform of the current scene with approximate RGB-based spectral shifts. It does not reconstruct the history of moving objects. Use a standard monocular perspective camera. Screen-space effects can show seams between captures. No input bindings, demo files or external services are required.

---

Godot 4.6.3 · 常规透视 Camera3D 的狭义相对论观察者插件

## 加入现有项目
1. 将 ZIP 解压到项目根目录，得到 `res://addons/facet_lightcone/plugin.cfg`。
2. 在「项目 → 项目设置 → 插件」启用 Fourth Facet · Lightcone。选中一个透视 Camera3D，运行「项目 → 工具 → Attach Relativistic Lens」。支持撤销。也可直接在该相机下添加 RelativisticLens 节点。
3. 运行场景。默认追踪实际移动，静止时原画面不变。快速试验可将 Motion 设为 Manual、Manual Beta 设为 0.8、World Direction 设为相机面向的世界方向。仅当前相机的镜头合成到屏幕，编辑器视图不受影响。

## 输入与接入
- Track 默认追踪相机的世界坐标差分。角色有摇臂或视角起伏时把 Motion Source 指向角色。跨门或卷绕后调用 `reset_motion()`。Teleport Distance 是单帧位移阈值。
- Velocity 由游戏每帧提供 `world_velocity`，单位为世界单位每秒。Light Speed 使用同一单位。默认勾选 Proper Velocity，与《第四面海》五景一样将运动速度 u 映射为 β = u / √(c²+u²)。若速度已经是坐标速度 v，取消勾选，改按 v/c 计算。Smoothing 是秒，零表示直接采样。
- Manual 使用 `manual_beta` 与 `world_direction`，允许原地改变观测速度，转头时保持世界运动方向不变。β 限制在 0 到 0.9999。
- 下面的代码放在现有相机控制器中。手动添加脚本节点也可以跳过编辑器插件，脚本和依赖同在目录内。

```gdscript
extends Camera3D

const Lens = preload("res://addons/facet_lightcone/relativistic_lens.gd")
var lens := Lens.new()

func _ready() -> void:
    add_child(lens)
    lens.motion = Lens.Motion.MANUAL
    lens.manual_beta = 0.8
    lens.world_direction = -global_basis.z
    lens.split = 0.5
```

在运动更新之后渲染。插件进程优先级为 500，需读取当前帧数值的 HUD 可用 600。`project_observed_ray(pixel)` 将变形后的准星还原为静止世界射线方向，起点取相机的 `get_camera_transform().origin`。`observed_pixel(point)` 用于世界标记投影，屏幕后方返回 `Vector2.INF`，屏外需自行判定，分屏时返回完整运动图的位置。`doppler_at(pixel)` 返回该像素频率比。像素使用当前 Viewport 的逻辑坐标。

## 参数和边界
- Aberration、Doppler Strength、Beaming Strength 可各自关闭。Adapted 用压缩曝光方便游览，Fixed 用固定增益，强频移时会发生过曝或近黑。Split 左边保留静止系图像。Capture Mask 与原镜头剔除层取交集。共动座舱应另用 2D 覆盖层或独立相机绘制。
- 首选单视锥，范围太大才切全景。Face Resolution 控制单面像素，Resolution Scale 控制采样倍率。极高速后向细节可单独关闭。`projection_mode` 和 `captures` 显示本帧策略及额外采样次数。主视口保留常规绘制；最重时有原画面、六个面和后向细节一共八次场景绘制。静止或停用没有额外 3D 采样，已分配的缓存随节点释放。
- 对当前时刻的静止世界图像做逐像素逆光行差。颜色来自显示 RGB 的拟合光谱，无法还原未记录的波长。不会回溯每个动态物体的世界线，不改变物理碰撞和游戏时钟。只支持普通单目透视投影。没有实现双目、正交、自定义偏轴投影或任意屏幕空间合成器的重投影。强依赖视角历史的效果、深度雾、自动曝光与透明物体需要单独验证，跨面可能出现差异。
- 插件没有绑定任何输入，也不依赖示例美术、Three.js、Node.js 或联网服务。
## Explore the demo

Import the `project.godot` from this repository or **Lightcone-Project.zip** and press **F5**. The first few seconds take you from rest to 0.8c. Press **Tab**, then **5**. Look for the moon above the right side of the pier. It started behind you.

![At 0.995c, the rear of the pier wraps around the observer](media/Horizon.png)

| Demo input | What changes |
| --- | --- |
| 1 – 6 or mouse wheel | Observe from a fixed point at 0, 0.35, 0.8, 0.95, 0.995 or 0.9999c |
| Click, mouse, Esc | Look around independently of travel direction, then release the cursor |
| B / Q | Reverse the observation velocity or aim it along your gaze |
| WASD, Space / Ctrl, Shift | Fly, rise / descend, boost. Press a number to stop and compare again |
| Tab / hold T / N | Split view, momentary original view, toggle lens |
| C / F | Toggle color and beaming together, switch exposure |
| H / R | Hide the demo instruments, return to the start |

## Scope and cost

- Aberration uses the inverse Lorentz transform per ray. Color shift and beaming use an approximate spectrum reconstructed from rendered RGB. The included lookup table is precomputed.
- The lens evaluates the current scene. It does not reconstruct moving objects at their retarded emission times, simulate gravity, or change the game clock.
- At rest there are no additional scene captures. Wider views switch from a single frustum to selected panorama faces. The most expensive mode uses six faces and an extra rear detail view in addition to the host render. Reduce **Face Resolution** or disable **Rear Detail** if needed.
- Use a standard monocular perspective camera. Screen-space effects and temporal histories can disagree between faces. The demo is a visual test scene with free flight and no building collision.


## 试玩

Godot 导入本目录下的 project.godot，按 F5。开场约一秒静止，随后自动推至 0.8c。定点档只改变观察者的光学速度，可以从同一个位置做对照。

- 按 **Tab** 左右分屏。在同一个位置依次按 **1、3、5、6**，观察前方行星缩小、两侧灯柱进入视野，原先位于后方的月亮和栈桥包围视野。定点时按 **B** 反向，比较红蓝移。按 **Q** 将运动轴对准当前视线。
- **1–6**、滚轮或点击下方六个档位。分别对应静止、0.35、0.8、0.95、0.995、0.9999 倍光速。点击空白处锁定鼠标，转头时世界运动方向保持不变。**Esc** 释放鼠标。
- **WASD** 切换为自由飞行，**Shift** 加速，**空格 / Ctrl** 上下移动，松手减速。飞行的速度按实际位移方向计算，示例中 c = 3。数字键可随时切回定点。场景用作取景测试，飞行没有建筑碰撞。
- **N** 开关镜头，按住 **T** 暂时看原画。**C** 只保留光行差或恢复光谱和增益，**F** 切换固定与适应曝光，**H** 隐藏界面，**R** 回到起点。右上角 D 是屏幕中心的频率比。
- 这些输入仅属于示例。只安装 addons/facet_lightcone 时不改变游戏按键或 HUD。

[Design notes](research.md) · [Validation](verification.md)

OpenAI Codex assisted with the Godot port, shaders, editor tools, procedural demo, icon, tests and documentation. Screenshots were captured in Godot.
