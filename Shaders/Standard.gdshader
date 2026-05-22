shader_type spatial;

group_uniforms ____Main____;
uniform sampler2D albedo : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D normal : hint_normal, filter_linear_mipmap_anisotropic;
uniform vec3 tint : source_color = vec3(1.0, 1.0, 1.0);
uniform float limiter : hint_range(0.0, 1.0, 0.1) = 0.1;

group_uniforms ___Weather____;
uniform bool dynamic = false;
uniform bool fractional = false;
uniform bool enableRain = false;
uniform bool enableSnow = false;
uniform float snowTop : hint_range(0.0, 1.0, 0.05) = 0.0;
uniform float snowSide : hint_range(0.0, 1.0, 0.05) = 0.0;
uniform float snowBottom : hint_range(0.0, 1.0, 0.05) = 0.0;

group_uniforms ____Effects____;
uniform bool occlusion = false;
uniform bool noise = false;
uniform bool metal = false;
uniform bool super = false;
uniform bool glow = false;
uniform bool viewmodel = false;
uniform float fresnel : hint_range(0.0, 1.0, 0.1) = 0.5;

// Globals
global uniform sampler2D Specular : filter_linear_mipmap_anisotropic;
global uniform sampler2D Noise : filter_linear_mipmap;
global uniform sampler2D Ripples : filter_linear_mipmap;
global uniform float Snow;
global uniform float Rain;
global uniform float Indoor;
global uniform float Viewmodel;

// Varyings
varying vec3 worldNormal;
varying vec3 worldPosition;
varying float bottomMask;
varying float objectY;

// Vertex ----------------------------------------

void vertex()
{
	worldNormal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	worldPosition = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	bottomMask = smoothstep(1.0, 0.0, VERTEX.y);
	objectY = MODEL_MATRIX[3].y;

	if (viewmodel)
	{
		float onetanfov = 1.0f / tan(0.5f * (Viewmodel * PI / 180.0f));
		float aspect = VIEWPORT_SIZE.x / VIEWPORT_SIZE.y;
		PROJECTION_MATRIX[1][1] = -onetanfov;
		PROJECTION_MATRIX[0][0] = onetanfov / aspect;
	}
}

// Fragment ----------------------------------------

void fragment()
{
	// Sample ----------------------------------------
	
	vec3 color = texture(albedo, UV).rgb * tint.rgb;
	vec3 detail = texture(normal, UV).rgb;
	float specular = texture(Specular, UV * 2.0).r;
	float roughness = 0.5;

	// Metal ----------------------------------------

	if (metal)
	{
		float metalness = pow(clamp(1.0 - dot(NORMAL, VIEW), fresnel, 1.0), 1.0);
		color *= mix(color, vec3(specular * 10.0), metalness);
	}
	if(super)
	{
		METALLIC = 1.0;
		roughness = 0.5;
		float metalness = pow(clamp(1.0 - dot(NORMAL, VIEW), fresnel, 1.0), 1.0);
		color *= mix(color, vec3(specular * 20.0), metalness);
	}

	// Snow ----------------------------------------

	if (enableSnow)
	{
		// Snow mask
		float snowMask = 1.0;

		// Fractional
		if (fractional)
		{
			float YFraction = abs(fract(objectY / 0.1) * 0.1);
			float epsilon = 0.0001;
			snowMask = float(min(YFraction, 0.1 - YFraction) > (0.005 + epsilon));
		}
		// Snow output
		float topCoverage = worldNormal.y + color.r - (1.0 - snowTop);
		float topOutput = smoothstep(0.8, 1.0, topCoverage + color.r);
		float sideCoverage = 1.0 + color.r - (1.0 - snowSide);
		float sideOutput = smoothstep(0.8, 1.0, sideCoverage + color.r);
		float bottomCoverage = 1.0 + color.r - (1.0 - snowBottom);
		float bottomOutput = smoothstep(0.8, 1.0, bottomCoverage * bottomMask + color.r);
		float snowOutput = topOutput + sideOutput + bottomOutput;
		color += vec3(0.2, 0.2, 0.2) * snowOutput * Snow * snowMask;
	}

	// Rain ----------------------------------------

	if (enableRain)
	{
		// Rain mask
		float rainMask = 1.0;
		float wetness;

		// Fractional
		if (fractional)
		{
			float YFraction = abs(fract(objectY / 0.2) * 0.2);
			float epsilon = 0.0001;
			rainMask = float(min(YFraction, 0.2 - YFraction) > (0.005 + epsilon));
		}

		// Rain output
		float rippleProjection = smoothstep(0.0, 0.5, worldNormal.y);
		float ripples = texture(Ripples, UV * 8.0).r;
		float rippleUV = texture(Noise, UV * 8.0 + TIME / 10.0).r;
		float rippleMask = smoothstep(0.5, 1.0, rippleUV * rippleProjection);
		float rainOutput = ripples * rippleMask * 1000.0;

		// Rain type
		if(dynamic)
		{
			wetness = mix(roughness, (roughness / 2.0) - rainOutput, Rain * (1.0 - Indoor));
			roughness = wetness;
		}
		else
		{
			wetness = mix(roughness, (roughness / 1.5) - rainOutput, Rain * rainMask);
			roughness = wetness;
		}
	}

	// Noise ----------------------------------------

	if (noise)
	{
		// Projection
		vec2 projection;
		if (abs(worldNormal).y > abs(worldNormal).x && abs(worldNormal).y > abs(worldNormal).z) { projection = worldPosition.xz; }
		else if (abs(worldNormal).x > abs(worldNormal).y && abs(worldNormal).x > abs(worldNormal).z) { projection = -worldPosition.zy; }
		else { projection = -worldPosition.xy; }

		// Planar mask
		vec3 absNormal = abs(worldNormal);
		float maxNormal = max(max(absNormal.x, absNormal.y), absNormal.z);
		float secondMax = max(min(absNormal.x, absNormal.y), min(max(absNormal.x, absNormal.y), absNormal.z));
		float transitionFactor = smoothstep(0.0, 1.0, maxNormal - secondMax);
		float planarMask = transitionFactor;

		// Noise projection
		float noiseLayer = texture(Noise, projection * vec2(0.1, 0.05)).r;
		color *= mix(1.0, noiseLayer, 0.4 * planarMask);

		// Specular mask
		float specularMask = planarMask;
		specularMask *= mix(1.0, 0.5, (1.0 - COLOR.r));

		// Specular projection
		float specularProjection = texture(Specular, projection * 0.2).r * specularMask;
		SPECULAR = specularProjection * smoothstep(0.0, limiter, color.r);
	}
	else
	{
		SPECULAR = specular * smoothstep(0.0, limiter, color.r);
	}

	// Occlusion ----------------------------------------
	
	if (occlusion)
	{
		color *= mix(1.0, 0.6, (1.0 - COLOR.r));
	}
	
	// Emission ----------------------------------------
	
	if (glow)
	{
		color += color * (1.0 - COLOR.r) * 100.0;
	}
	
	// Output ----------------------------------------
	
	ALBEDO = color;
	ROUGHNESS = roughness;
	NORMAL_MAP = detail;
}

// Custom lighting ----------------------------------------

float diffuse_burley(float cNdotL, float cNdotV, float cHdotL, float sigma)
{
	float FD90 = 2.0 * sigma * cHdotL * cHdotL - 0.5;
	float fd_L = 1.0 + (FD90) * pow(1.0 - cNdotL, 5.0);
	float fd_V = 1.0 + (FD90) * pow(1.0 - cNdotV, 5.0);
	return  fd_V * fd_L * cNdotL * 0.318309;
}
vec3 specular_schlick_ggx(float cNdotL, float cNdotV, float cHdotN, float cHdotL, vec3 rho, float sigma, float m, float s)
{
	float a = sigma * sigma;
	float a2 = a * a;
	float D = 1.0 + (a2 - 1.0) * cHdotN * cHdotN;
	D = a2 / (PI * D * D);
	float G = 0.5 / mix(2.0 * cNdotL * cNdotV, cNdotL + cNdotV, a);
	float dielectric = 0.16 * s * s;
	vec3 f0 = mix(vec3( dielectric ), rho, vec3( m ));
	float f90 = clamp(dot(f0, vec3(16.5)), m, 1.0);
	vec3 F = f0 + (f90 - f0) * pow(1.0 - cHdotL, 5.0);
	return max(D * G * F * cNdotL, 0.0);
}
void light()
{
	vec3 color = texture(albedo, UV).rgb * tint.rgb;
	float specular = texture(Specular, UV).r;

	vec3 n = normalize( NORMAL );
	vec3 l = normalize( LIGHT );
	vec3 v = normalize( VIEW );
	vec3 h = normalize(v + l);
	float NdotL = dot(n, l);
	float NdotV = dot(n, v);
	float HdotN = dot(h, n);
	float HdotL = dot(h, l);
	float cNdotL = max(NdotL, 0.0);
	float cNdotV = max(NdotV, 0.0);
	float cHdotN = max(HdotN, 0.0);
	float cHdotL = max(HdotL, 0.0);
	float diff = diffuse_burley(cNdotL, cNdotV, cHdotL, ROUGHNESS);
	vec3 spec = specular_schlick_ggx(cNdotL, cNdotV, cHdotN, cHdotL, ALBEDO, ROUGHNESS, METALLIC, specular * smoothstep(0.0, limiter, color.r));

	if (metal)
	{
		DIFFUSE_LIGHT += LIGHT_COLOR * ATTENUATION * smoothstep(0.0, 1.0, diff);
		SPECULAR_LIGHT += LIGHT_COLOR * ATTENUATION * spec * 5.0;
	}
	else
	{
		DIFFUSE_LIGHT += LIGHT_COLOR * ATTENUATION * diff;
		SPECULAR_LIGHT += LIGHT_COLOR * ATTENUATION * spec;
	}
}
