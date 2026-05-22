shader_type spatial;
render_mode cull_disabled;

group_uniforms ____Main____;
uniform sampler2D albedo : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D normal : hint_normal, filter_linear_mipmap;
uniform vec3 tint : source_color = vec3(1.0, 1.0, 1.0);
uniform float opacity : hint_range(0.0, 1.0, 0.1) = 1.0;

group_uniforms ____Weather____;
uniform bool enableSnow = false;
uniform bool snowProjection = false;
uniform float snowPosition : hint_range(-2.0, 2.0, 0.1) = 0.0;
uniform float snowContrast : hint_range(0.0, 1.0, 0.1) = 0.5;

group_uniforms ____Effects____;
uniform bool metal = false;

// Globals & varyings
global uniform float Snow;
varying vec3 worldNormal;

// Fragment ----------------------------------------

void fragment()
{
	// Sample textures
	vec3 color = texture(albedo, UV).rgb * tint.rgb;
	vec3 detail = texture(normal, UV).rgb;
	float alpha = texture(albedo, UV).a;
	
	// Snow
	if (enableSnow)
	{
		float snowDirection = snowProjection ? 1.0 : worldNormal.y;
		float snowCoverage = snowDirection * (1.0 + detail.g) - snowPosition;
		float snowBlending = smoothstep(snowContrast, 1.0, snowCoverage - detail.r);
		color += vec3(0.2, 0.2, 0.2) * snowBlending * Snow;
	}
	
	// Metal
	if (metal)
	{
		METALLIC = 1.0;
	}
	
	// Desaturation (Winter)
	float desaturation = mix(0.0, 0.5, Snow);
	float luminance = dot(color, vec3(0.299, 0.587, 0.114));
	color = mix(color, vec3(luminance), desaturation);

	// Output
	ALBEDO = color;
	SPECULAR = 0.0;
	ROUGHNESS = 1.0;
	NORMAL_MAP = detail;
	ALPHA = alpha * opacity;
	ALPHA_SCISSOR_THRESHOLD = 0.0;
	ALPHA_ANTIALIASING_EDGE = 0.1;
}