# 实测 · 2027-01-01

Godot 4.6.3 stable，Apple M5，macOS。使用引擎实际渲染并回读结果。测试数据只适用于本示例和本机。

| 检查 | 结果 |
| --- | --- |
| 静止、前进、后退、横移、垂直、斜向，随机视场角与横竖比 | 108000 条射线均被采样视锥或保留的视图覆盖。逆变换最大单位球弦长误差 0.00002135 |
| 0.8c 检查 | 迎面 D = 3，正后方 D = 1/3，观测者侧方 D = 0.6，源场景侧方目标出现在前方 36.87° |
| Metal Mobile 与 Forward+ | 8 个方向编码帧，单帧抽样 2840 像素，通道最大绝对差各不超过 0.0042、0.0033（范围 0–1） |
| OpenGL Compatibility | 同一组帧，按该后端的 [sRGB 输出约定](https://docs.godotengine.org/en/4.6/tutorials/shaders/shader_reference/spatial_shader.html) 计算预期值，最大通道差 0.0233 以内 |
| 三种后端 | 白点红蓝移、分屏、手动关停、实际及固有速度切换、转头、瞬移、自动跟踪、切换主相机与销毁检查均通过 |
| 独立安装 | 将插件 ZIP 解压到空白工程。在普通 StandardMaterial3D 红球位于相机后侧 135° 时，0.98c 把球带入 800×450 输出的 (551.20, 225.00)。原始像素为黑，采样后为红，剔除后变黑。反查射线误差 1.2×10⁻⁷ |
| 发布版 | 本地 Mac 应用验证签名后启动，回读 130 帧并检查画面。为本地开发签名，未经 Apple 公证 |

### 帧间隔

1152×648，Mobile，单面 608，MSAA 2×。关闭垂直同步，每档预热 18 帧再采集 100 帧。使用进程时钟测量两次 frame_post_draw 信号间隔，包含调度与显示系统影响。该数据不能用来推算纯 GPU 成本，亦不能据此断定升速能增加帧率。

| β | 额外视图 | 中位毫秒 | P95 毫秒 |
| --- | ---: | ---: | ---: |
| 0 | 0 | 11.25 | 19.58 |
| 0.17 | 1 | 9.76 | 18.83 |
| 0.8 | 5 | 9.30 | 18.96 |
| 0.995 | 7 | 8.97 | 17.95 |

### 复测命令

```sh
godot --headless --import
godot -- --atlas
godot --headless --script res://tests/geometry.gd
for mode in mobile forward_plus gl_compatibility
do
  godot --rendering-method "$mode" --resolution 640x360 --script res://tests/renderer.gd
done
godot --resolution 800x450 --script res://tests/installation.gd
godot --resolution 1152x648 --disable-vsync --script res://tests/bench.gd
```

插件内的“自动曝光”是固定函数的动态范围压缩。与测光表、HDR 辐亮度校准或瞬态传播实验有区别。测试验证方向与基本色彩趋势，未宣称还原绝对光谱。
