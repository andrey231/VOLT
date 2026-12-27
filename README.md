# VOLT

VOLT (Vulkan-Oriented Light Tracing) is a GLSL shader pack for [LuxelWave](https://github.com/andrey231/PathTracer) on Minecraft Java Edition 26.4.1. It implements Pack API v1.

[Download VOLT 0.3.3](https://github.com/andrey231/VOLT/releases/download/v0.3.3/VOLT-0.3.3.zip) · [Get LuxelWave](https://github.com/andrey231/PathTracer/releases/tag/v0.1.0-beta.10)

## Features

- **Sky and clouds.** Sunlight changes through twilight, and the moon follows Minecraft's lunar phases. Choose Minecraft clouds or volumetric clouds with self-shadowing, reflections and soft shadows on terrain.
- **Volumetric lighting.** Sunbeams pass through gaps in the Overworld canopy. Rain and low elevations thicken the haze. Local lights illuminate Nether fog, while violet mist and flashes light up the End.
- **Water.** In daylight, the distant water tint fades in from 36 to 96 blocks to match the transparency transition in LuxelWave beta 7.
- **Materials and reflections.** LabPBR maps add surface detail and control how materials reflect light. Direct light produces highlights on glossy surfaces.
- **Color and exposure.** LuxelWave's ACES 2.0 output transform maps the scene to SDR or HDR displays.

## Installation

1. Install LuxelWave and its Fabric dependencies. Select the Vulkan backend.
2. Copy `VOLT-0.3.3.zip` to `shaderpacks/` in the game profile. Keep the archive intact.
3. Open **Options → Shader Packs**, select **VOLT** and click **Done**.

## Screenshots

Select a screenshot to open the full-resolution image.

| Sunset over the lake | Village in daylight |
| :---: | :---: |
| [![Warm light over a lakeside forest](docs/screenshots/sunset.png)](docs/screenshots/sunset.png) | [![A hilltop village and clouds reflected in the river](docs/screenshots/village.png)](docs/screenshots/village.png) |
| **Sunbeams through the canopy** | **Cherry grove at night** |
| [![Sunbeams through oak and birch trees](docs/screenshots/forest-rays.png)](docs/screenshots/forest-rays.png) | [![Falling petals under a moonlit canopy](docs/screenshots/night-grove.png)](docs/screenshots/night-grove.png) |
| **Warped forest** | **Trial chamber** |
| [![Lava falls illuminating a warped forest in the Nether](docs/screenshots/warped-forest.png)](docs/screenshots/warped-forest.png) | [![Copper bulbs illuminating a trial spawner](docs/screenshots/trial-chamber.png)](docs/screenshots/trial-chamber.png) |

## Shader Settings

Open **Options → Shader Packs → Shader Settings** with VOLT selected. LuxelWave manages ray counts, denoising and HDR output. Press **F8** to recompile the active pack.

| Setting | Default | Range | Effect |
| --- | ---: | :---: | --- |
| Sky bounce brightness | 200% | 100–300% | Adjusts indirect light from the sky and clouds. |
| Sun intensity | 7.8 | 0–20 | Changes direct sunlight. |
| Moon intensity | 0.208 | 0–1 | Changes direct moonlight. |
| Volumetric clouds | Off | Off / On | Off keeps Minecraft clouds. On uses the Japan cloud shapes. Volumetric clouds extend to three times the Minecraft cloud distance setting, capped at 6,912 blocks. Enable clouds in Minecraft video settings first. Requires a LuxelWave build with `PT_CLOUD_VOLUME_API`. |
| Cloud brightness | 1.1 | 0–4 | Adjusts how bright clouds appear. |
| Block light | 12.0 | 0–40 | Scales light cast by nearby blocks. |
| Emission | 2.8 | 0–20 | Adjusts the brightness of glowing materials. |
| Fullbright | 1.0 | 0–8 | Controls layers such as glowing text. |
| Volumetric fog | On | On / Off | Traces light through air. Turning it off skips the fog pass and disables sunbeams. |
| Fog density | 0.8 | 0–3 | Scales scattering and extinction across the view distance. |
| God rays | 1.0 | 0–3 | Controls Overworld sunbeams. Set to 0 to keep fog without beams. |
| Nether fog | On | On / Off | Enables local light scattering in the Nether when volumetric fog is on. |
| End fog | On | On / Off | Adds mist between End islands when volumetric fog is on. |
| Specular highlights | On | On / Off | Enables highlights from direct light. |
| Normal maps | On | On / Off | Uses LabPBR normals for surface detail. |
| OpenGL normals | Off | On / Off | Flips the green channel if surface relief looks inverted. |
| Exposure | 1.0 | 0.05–8 | Adjusts brightness before tone mapping. |
| ACES 2.0 tone mapping | On | On / Off | Maps scene brightness to the display range. |

## Build

Run `python build.py` from the repository root. The script uses the Python 3 standard library and writes `dist/VOLT-0.3.3.zip`. The archive contains the manifest, license, icon, option definitions and GLSL sources. LuxelWave compiles the shaders at resource load time.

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

## License

VOLT is licensed under the [Mozilla Public License 2.0](LICENSE) (MPL-2.0).
