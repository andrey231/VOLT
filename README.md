# VOLT

VOLT (Vulkan-Oriented Light Tracing) is a GLSL shader pack for [LuxelWave](https://github.com/andrey231/PathTracer) on Minecraft Java Edition 26.3. It implements Pack API v1.

[Download VOLT 0.2.0](https://github.com/andrey231/VOLT/releases/download/v0.2.0/VOLT-0.2.0.zip) · [Get LuxelWave](https://github.com/andrey231/PathTracer/releases/tag/v0.1.0-beta.1)

## Installation

1. Install LuxelWave and its Fabric dependencies. Select the Vulkan backend.
2. Copy `VOLT-0.2.0.zip` to `shaderpacks/pathtracer/` in the game profile. Keep the archive intact.
3. Open **Options → Shader Packs**, select **VOLT** and click **Done**.

Use **Shader Settings** to edit pack parameters. Press **F8** to recompile the active pack. The host mod manages ray counts, denoising and HDR output.

## Screenshots

Select a screenshot to open the full-resolution image.

| Sunset over the lake | Village in daylight |
| :---: | :---: |
| [![Warm light over a lakeside forest](docs/screenshots/sunset.png)](docs/screenshots/sunset.png) | [![A hilltop village and clouds reflected in the river](docs/screenshots/village.png)](docs/screenshots/village.png) |
| **Sunbeams through the canopy** | **Cherry grove at night** |
| [![Sunbeams through oak and birch trees](docs/screenshots/forest-rays.png)](docs/screenshots/forest-rays.png) | [![Falling petals under a moonlit canopy](docs/screenshots/night-grove.png)](docs/screenshots/night-grove.png) |
| **Warped forest** | **Trial chamber** |
| [![Lava falls illuminating a warped forest in the Nether](docs/screenshots/warped-forest.png)](docs/screenshots/warped-forest.png) | [![Copper bulbs illuminating a trial spawner](docs/screenshots/trial-chamber.png)](docs/screenshots/trial-chamber.png) |

## Build

Run `python build.py` from the repository root. The script uses the Python 3 standard library and writes `dist/VOLT-0.2.0.zip`. The archive contains the manifest, icon, option definitions and GLSL sources. LuxelWave compiles the shaders at resource load time.

## Shader modules

[pack.json](pack.json) specifies the API version and module paths. [options.glsl](options.glsl) defines the default values, ranges and menu labels.

| Module | Function |
| --- | --- |
| [material.glsl](shaders/material.glsl) | Decode LabPBR surface properties, normal maps and emission |
| [brdf.glsl](shaders/brdf.glsl) | Evaluate diffuse and GGX specular reflection |
| [sky.glsl](shaders/sky.glsl) | Select the sky for each dimension and shade clouds |
| [overworld.glsl](shaders/atmosphere/overworld.glsl) | Compute painted and indirect sky colors, solar and lunar irradiance |
| [nether.glsl](shaders/atmosphere/nether.glsl) | Compute Nether air color and scattering for indirect rays |
| [end.glsl](shaders/atmosphere/end.glsl) | Shade the End sky, flashes and afterglow |
| [fog.glsl](shaders/atmosphere/fog.glsl) | Compute volumetric scattering, extinction and sun shafts |
| [lights.glsl](shaders/lights.glsl) | Apply emitter color mapping and distance attenuation with a cutoff at the light level plus one block |
| [tonemap.glsl](shaders/tonemap.glsl) | Apply exposure and call the host's ACES 2.0 output transform |

The visible sky and diffuse sky lighting use separate color functions. Solar elevation controls the day and twilight transitions. The pack uses Minecraft's sun and moon textures, lunar phases, star positions and cloud geometry.

## Volumetric fog

**God rays** controls sunlight scattered through gaps in foliage and structures in the Overworld. The default is 1.0. Set it to 0 to disable the shafts or increase it to 3 for stronger contrast. It uses the volumetric fog pass.

**Volumetric fog** integrates scattering and extinction through Overworld air up to the configured render distance. A single volume covers both near shadows and distant aerial perspective. Rain and low elevations increase density. The scattering color gradually shifts toward the sky palette with distance.

**Fog density** ranges from 0 to 3 and defaults to 0.8. Disable **Volumetric fog** to skip the entire pass. Requires a LuxelWave build with full-range fog support.
