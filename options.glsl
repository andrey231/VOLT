// @group Lighting
#define PT_SKY_LIGHT_PERCENT 200 // [100..300] Sky bounce brightness | Scales diffuse light from the sky and clouds, in percent.
#define SUN_INTENSITY 7.8 // [0..20] Sun intensity | Brightness of direct sunlight.
#define MOON_INTENSITY 0.208 // [0..1] Moon intensity | Brightness of direct moonlight.
#define BLOCK_LIGHT_INTENSITY 12.0 // [0..40] Block light | Brightness of light from nearby blocks.
#define EMISSION_INTENSITY 2.8 // [0..20] Emission | Brightness of emissive materials.
#define FULLBRIGHT_INTENSITY 1.0 // [0..8] Fullbright | Brightness of fullbright layers such as glowing text.

// @group Image
#define PT_VOLUMETRIC_FOG true // [false true] Volumetric fog | Trace light through the air.
#define PT_END_FOG true // [false true] End fog | Add violet mist between distant islands when volumetric fog is enabled.
#define PT_NETHER_FOG true // [false true] Nether fog | Scatter local light in Nether air when volumetric fog is enabled.
#define FOG_DENSITY 0.8 // [0..3] Fog density | Scales scattering and extinction across the entire view distance.
#define GOD_RAYS 1.0 // [0..3] God rays | Sun shafts in shadowed Overworld air. Requires volumetric fog. Set to zero to disable.
#define PT_TONE_MAPPING true // [false true] ACES 2.0 tone mapping | Maps scene brightness to the SDR or HDR output range.
#define EXPOSURE 1.0 // [0.05..8] Exposure | Adjusts scene exposure before tone mapping.
#define VOLUMETRIC_CLOUDS false // [false true] Volumetric clouds | Use Japan volumetric clouds instead of Minecraft clouds. Requires cloud rendering in Video Settings.
#define CLOUD_BRIGHTNESS 1.1 // [0..4] Cloud brightness | Adjusts the brightness of clouds.

// @group Materials
#define SPECULAR true // [false true] Specular highlights | Enables highlights from direct light.
#define NORMAL_MAPS true // [false true] Normal maps | Uses LabPBR normal maps for surface detail.
#define LABPBR_NORMAL_OPENGL false // [false true] OpenGL normals | Flips the green channel of LabPBR normal maps.
