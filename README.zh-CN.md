# Lightcone

为 Godot 4 的 `Camera3D` 添加光行差、多普勒频移和相对论聚光效果。

| 静止 | 0.995 倍光速 |
|:---:|:---:|
| ![落日栈桥](docs/media/Still.png) | ![同一位置的近光速视野](docs/media/Horizon.png) |

[插件](https://github.com/Hronrad/godot-lightcone/releases/download/v0.1.2/Lightcone-Godot-0.1.2.zip) · [示例工程](https://github.com/Hronrad/godot-lightcone/releases/latest/download/Lightcone-Project.zip) · [视频](https://github.com/Hronrad/godot-lightcone/releases/latest/download/Lightcone.mp4) · [接入说明](docs/camera.md#加入现有项目) · [English](README.md)

1. 将插件解压到 `project.godot` 所在目录，在「项目设置 → 插件」启用 **Fourth Facet · Lightcone**。
2. 选中透视相机，点击「项目 → 工具 → Attach Relativistic Lens」。

示例工程中按 **F5** 运行，**Tab** 分屏对照，**1–6** 切换速度。

Godot 4.6.3 · [MPL-2.0](LICENSE)
