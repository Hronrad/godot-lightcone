# 普通 3D 游戏场景的相对论相机 · 先例与设计取舍

2027-01-01，针对《第四面海》第一项插件验证。这里的目标是让现有透视 Camera3D 在任意运动方向、任意注视方向下，从当前普通几何和天空取样，同时显示光行差、颜色与明暗变化。动态光时、四维、分形和黑洞是不同层次的问题。

## 调研结论

有可运行的类似项目。在本次检索的 Godot 公开资产和代码中，尚未找到同时满足上述条件、直接装到普通相机下的现成 Godot 插件。这个判断不覆盖私有仓库或未被索引的项目。

| 项目与可核查源码 | 已有能力 | 与需求的差距或可借鉴处 |
| --- | --- | --- |
| [Godot StarFlight](https://github.com/sjrankin/StarFlight/blob/main/shaders/stars.gdshader#L51-L88) | 逐星方向、温度、亮度变换。支持看向运动轴以外的方向 | 适用于已知恒星温度的点星材质。常规建筑没有温度字段 |
| [Godot Astrarium](https://github.com/XeIris/Astrarium/blob/main/shaders/sky/sky.gdshaderinc#L152-L182) | 对背景天空做逆光行差和频移 | 与本项目的角度模型接近。天空采样接口不能覆盖近景 |
| [Godot Lightspeed](https://github.com/LucasVinicius314/lightspeed/blob/main/plan.md#L30-L37) | [动态物体位姿历史和延迟显示](https://github.com/LucasVinicius314/lightspeed/blob/main/shaders/delayed_visual.gdshader) | 计划中明确光行差和多普勒仍未覆盖。是下一步移动列车可借鉴的方向 |
| [Godot Relativity](https://github.com/liggxibbler/godot_relativity/blob/master/shader_handler.gd) | Camera2D 控制程序化太空画面 | 特定场景的全屏效果 |
| [Godot 3 两体演示](https://guschuma.itch.io/special-relativity-simulation) · [源码](https://github.com/guschuma/special-relativity-sim) | 两个物体的交互教学 | 适合比较运动系，使用独立二维模型 |
| [Camera Reprojection](https://godotengine.org/asset-library/asset/5701) | 用上一帧颜色与深度重投影 | 目标是平滑相机运动。相机背后缺失的像素需要额外采集 |
| [MIT Game Lab OpenRelativity](https://github.com/MITGameLab/OpenRelativity) | Unity 框架，材质与网格配合处理运动物体 | 是通用集成的先例。首版采用无需替换材质的相机路线 |
| [Bevy Finite Light](https://docs.rs/finite_light_bevy/latest/finite_light_bevy/) · [可玩](https://joshburkart.gitlab.io/finite-light/) | GPU 按顶点把物体世界线与过去光锥求交 | 支持动态物体外观，文档列明未含多普勒和聚光 |
| [图宾根相对论骑行](https://www.relativity-visualized.com/tuebingen/5) · [图像法论文](https://ocw.mit.edu/courses/8-033-relativity-fall-2006/db5e30a762bb0087e101cfa77eb44ada_weiskopf.pdf) | 从观察位置取六个面的环境图，按像素重映射 | 与本相机原理最接近。可优化为单视锥、按需面采样 |
| [KSP Relativity](https://github.com/Vannadin/Relativity/blob/main/docs/design.md) | 静态星图配合后向窄角镜头 | 后方区域会在接近光速时放大。本项目延续已有的实时后向细节混合 |

在 [Godot Asset Library 4.7 查询](https://godotengine.org/asset-library/api/asset?godot_version=4.7&filter=relativity) 中分别使用 `relativity`、`relativistic`、`lorentz`、`doppler`、`aberration` 均为 0 条，用 `reprojection` 能查到相机重投影插件。也检索了 GitHub 的 Godot、GDScript 和特定 shader 源文件。未直接引入上述项目代码。沿用《第四面海》已有的方向映射、视锥极值、后向补图和光谱拟合。

## 为什么需要额外视图

相机向世界看去的单位视线为 s，沿世界坐标中单位向量 a 运动，速度比 β。令 μ = a·s，g = √(1−β²)，D = g/(1−βμ)。静止场景的采样方向为 normalize(g(s−μa)+(μ−β)a)。在着色器中用 |s−a|²/2 计算 1−μ 来保留轴线附近的精度。固定曝光和自动补偿共用频移表。

水平视野 90°、正向 0.99c 时，沿水平大圆所需的源角宽为 4 atan(√((1+β)/(1−β)) tan(90°/4))，约 321°。只有现成屏幕像素无法解决这个问题。插件用原相机所在 [World3D 的子视口](https://docs.godotengine.org/en/4.6/classes/class_subviewport.html) 逐帧采样。能容纳整个角域时，转动虚拟相机，用四边极值拟合一个居中透视窗。超出阈值时保守排除无交集的立方体面，面边界留出额外纹素。非常高的速度下会补拍一张后向细节图。

色彩查表沿用原作的近似反射谱与 6504 K 光源，颜色匹配采用 [Wyman 等人的拟合](https://jcgt.org/published/0002/02/01/paper.pdf)。RGB 已经过引擎的显示映射，不能恢复真实谱辐亮度。当前版本适合静止物体和美术预览。移动物体仍按本帧位置取样。如果要在列车侧面看到正确的发光时刻和 Terrell 外观，需要独立的运动历史和光锥求交模块。

## 验证边界

普通透视场景可用，主视口继续常规渲染。开启镜头增加 1 到 7 个采样视图。低成本场景的耗时不能直接外推到有体积雾、动态阴影和高面数资产的游戏。多视角独立渲染也会让基于屏幕空间及历史的效果产生差异。建议下一步在已有写实素材上测不同采样分辨率和可接受的时域稳定性。
