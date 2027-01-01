# Lightcone for Godot 4

[中文说明](README.zh-CN.md) · [Camera API](addons/facet_lightcone/README.md) · [Downloads and video](https://github.com/Hronrad/godot-lightcone/releases/latest)

**What would the same pier look like at 80% of the speed of light?** The camera below stays in one place. The left half shows the original view. On the right, light from the sides bends into view and the colors shift with the angle of each ray.

![The same pier at rest on the left and at 0.8c on the right](docs/media/Compare.png)

Lightcone brings the observer optics from *The Fourth Facet* (《第四面海》) to standard perspective `Camera3D` nodes. It samples the existing world, including objects behind the camera. Your meshes, materials, input bindings and physics stay intact.

## Install in an existing project

1. Download **Lightcone-Godot-0.1.1.zip** from [Releases](https://github.com/Hronrad/godot-lightcone/releases). Extract it next to `project.godot`. You should have `res://addons/facet_lightcone/plugin.cfg`.
2. Enable **Fourth Facet · Lightcone** in **Project → Project Settings → Plugins**. Select the current perspective camera, then choose **Project → Tools → Attach Relativistic Lens**.
3. Run the scene. By default the lens tracks camera motion. For an immediate comparison, set **Motion** to **Manual**, **Manual Beta** to `0.8`, **World Direction** to the camera's forward direction in world space and **Split** to `0.5`.

The editor action is optional. You can [attach the node from GDScript](addons/facet_lightcone/README.md) and supply your own velocity or direction. Tested on Godot **4.6.3** with Mobile, Forward+ and Compatibility on macOS.

## Explore the demo

Import the `project.godot` from this repository or **Lightcone-Project.zip** and press **F5**. The first few seconds take you from rest to 0.8c. Press **Tab**, then **5**. Look for the moon above the right side of the pier. It started behind you.

![At 0.995c, the rear of the pier wraps around the observer](docs/media/Horizon.png)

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

[Design notes and references (中文)](docs/research.md) · [Validation, benchmarks and commands (中文)](docs/verification.md)

## Development

```sh
godot --headless --import
godot --headless --script res://tests/geometry.gd
godot --resolution 800x450 --script res://tests/installation.gd
```

The installation test needs a graphics device. The optional `tools/bake.mjs` expects a separate authoring module from the original game. The addon and demo run directly from the checked-in files without that module, Node.js or network access.

OpenAI Codex assisted with the Godot port, shaders, editor integration, procedural demo, icon, tests and documentation. The screenshots are in-engine captures.

## License

Copyright © 2027 Hronrad. The Lightcone addon and accompanying example project are licensed under the [Mozilla Public License 2.0](LICENSE). The standalone addon includes its own copy. If you distribute the addon in a game, make the covered source files, including your changes, available to recipients under the MPL and tell them where to get them. Independent game files can keep their own licenses.
