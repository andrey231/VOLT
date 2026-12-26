#include "shaders/atmosphere/nether.glsl"
#include "shaders/atmosphere/overworld.glsl"
#include "shaders/atmosphere/end.glsl"

vec3 pt_sky(vec3 dir) {
	if (pt.params.z == 2.0) return volt_end_sky(dir);
	if (pt.params.z == 1.0) return volt_nether_air();
	if (pt.sunDir.w <= 0.0) return pt_srgb_to_linear(pt.skyColor.rgb) * 0.05;

	vec3 sun = normalize(pt.sunDir.xyz);
	float weather = mix(mix(0.82, 0.64, pt.camPos.w), 1.0, volt_clear());
	if (pt_indirectSky) return volt_indirect_sky(dir, sun) * weather;

	vec3 sky = volt_painted_sky(dir, sun) * weather;
	vec4 disk = pt_sun_sprite(dir);
	vec4 moon = pt_moon_sprite(dir);
	vec3 warm = mix(vec3(1.0, 0.57, 0.28), vec3(1.0, 0.94, 0.78), volt_day(sun.y));
	sky += 3.2 * warm * pt_srgb_to_linear(disk.rgb) * disk.a * volt_clear();
	sky += vec3(0.86, 1.04, 1.23) * pt_srgb_to_linear(moon.rgb) * moon.a * volt_clear();
	return sky + vec3(0.59, 0.76, 0.89) * pt_stars(dir);
}

vec3 pt_cloud(vec3 n, vec3 color) {
	vec3 sd = normalize(pt.sunDir.xyz);
	float day = volt_day(sd.y);
	vec3 tint = mix(vec3(1.03, 0.77, 0.69), vec3(1.15, 1.11, 0.94), day);
	vec3 base = pt_srgb_to_linear(color) * tint;
	if (!pt_indirectSky && pt.params.z == 0.0) {
		vec3 white = mix(vec3(1.40, 1.59, 1.96), vec3(2.45, 2.40, 2.19), smoothstep(-1.0, 0.5, n.y));
		base *= mix(vec3(1), white, day * volt_clear());
	}
	float face = n.y > 0.5 ? 1.0 : (n.y < -0.5 ? 0.7 : (abs(n.x) > 0.5 ? 0.9 : 0.8));
	float sun = max(dot(n, sd), 0.0) * smoothstep(-0.05, 0.15, sd.y) * volt_clear();
	vec3 nightTint = pt.sunDir.w > 0.0 ? vec3(0.034, 0.065, 0.153) : vec3(0.021, 0.056, 0.089);
	vec3 night = nightTint * mix(0.5, 1.0, volt_clear());
	return mix(night, base, smoothstep(-0.19, 0.04, sd.y)) * (face * CLOUD_BRIGHTNESS + 0.25 * sun);
}

#if VOLUMETRIC_CLOUDS && PT_CLOUD_VOLUME_API >= 2
#define PT_VOLUME_CLOUDS
#include "shaders/atmosphere/clouds.glsl"
#endif

#include "shaders/atmosphere/fog.glsl"
