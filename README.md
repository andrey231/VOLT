# VOLT

VOLT (Vulkan-Oriented Light Tracing) is a GLSL shader pack for [Path Tracer](https://github.com/andrey231/PathTracer) on Minecraft Java Edition 26.3. It implements Pack API v1.

## Installation

1. Install Path Tracer and its Fabric dependencies. Select the Vulkan backend.
2. Copy `VOLT-0.2.0.zip` to `shaderpacks/pathtracer/` in the game profile. Keep the archive intact.
3. Open **Options → Shader Packs**, select **VOLT** and click **Done**.

Use **Shader Settings** to edit pack parameters. Press **F8** to recompile the active pack. The host mod manages ray counts, denoising and HDR output.

## Build

Run `python build.py` from the repository root. The script uses the Python 3 standard library and writes `dist/VOLT-0.2.0.zip`. The archive contains the manifest, icon, option definitions and GLSL sources. Path Tracer compiles the shaders at resource load time.

## Shader modules

[pack.json](pack.json) specifies the API version and module paths. [options.glsl](options.glsl) defines the default values, ranges and menu labels.

| Module | Function |
| --- | --- |
| [material.glsl](shaders/material.glsl) | Decode LabPBR surface properties, normal maps and emission |
| [brdf.glsl](shaders/brdf.glsl) | Evaluate diffuse and GGX specular reflection |
| [sky.glsl](shaders/sky.glsl) | Compute visible sky radiance, indirect sky lighting, cloud shading and solar and lunar irradiance |
| [lights.glsl](shaders/lights.glsl) | Apply emitter color mapping and distance attenuation with a cutoff at the light level plus one block |
| [tonemap.glsl](shaders/tonemap.glsl) | Apply exposure and call the host's ACES 2.0 output transform |

The visible sky and diffuse sky lighting use separate color functions. Solar elevation controls the day and twilight transitions. The pack uses Minecraft's sun and moon textures, lunar phases, star positions and cloud geometry.
