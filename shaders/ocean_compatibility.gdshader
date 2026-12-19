shader_type spatial;
render_mode cull_disabled, depth_draw_opaque, diffuse_burley, specular_schlick_ggx;

// Lightweight animated water for Godot 4 Compatibility renderer.
// No compute shaders, depth-texture dependency, or external assets.

uniform vec4 deep_color : source_color = vec4(0.015, 0.16, 0.30, 1.0);
uniform vec4 shallow_color : source_color = vec4(0.05, 0.58, 0.66, 1.0);
uniform vec4 foam_color : source_color = vec4(0.62, 0.82, 0.81, 1.0);

uniform float wave_height = 0.38;
uniform float wave_frequency = 0.105;
uniform float wave_speed = 0.8;
uniform float second_wave_height = 0.20;
uniform float second_wave_frequency = 0.16;
uniform float second_wave_speed = 1.15;

uniform float color_blend_scale = 0.035;
uniform float shoreline_z = 0.0;
uniform float shoreline_width = 1.55;
uniform float foam_strength = 1.0;
uniform float foam_wave_scale = 0.27;
uniform float surface_roughness : hint_range(0.0, 1.0) = 0.18;
uniform float reflection_strength : hint_range(0.0, 1.0) = 0.55;

varying vec3 water_world_position;
varying float wave_height_value;

void vertex() {
    vec2 p = VERTEX.xz;

    float a1 = dot(p, normalize(vec2(1.0, 0.35))) * wave_frequency + TIME * wave_speed;
    float a2 = dot(p, normalize(vec2(-0.42, 1.0))) * second_wave_frequency - TIME * second_wave_speed;

    float a3 = dot(p, normalize(vec2(0.82, -0.58))) * 0.23 + TIME * 1.45;
    float h1 = sin(a1) * wave_height;
    float h2 = sin(a2) * second_wave_height;
    float h3 = sin(a3) * 0.085;
    VERTEX.y += h1 + h2 + h3;

    float dx = cos(a1) * wave_height * wave_frequency * 0.936 + cos(a2) * second_wave_height * second_wave_frequency * -0.387 + cos(a3) * 0.085 * 0.23 * 0.82;
    float dz = cos(a1) * wave_height * wave_frequency * 0.328 + cos(a2) * second_wave_height * second_wave_frequency * 0.922 - cos(a3) * 0.085 * 0.23 * 0.58;
    NORMAL = normalize(vec3(-dx, 1.0, -dz));

    water_world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
    wave_height_value = h1 + h2 + h3;
}

void fragment() {
    float broad_wave = sin(water_world_position.x * color_blend_scale + TIME * 0.22)
        * cos(water_world_position.z * color_blend_scale * 0.8 - TIME * 0.18);
    float shallow_mix = clamp(0.42 + broad_wave * 0.18 + wave_height_value * 0.25, 0.0, 1.0);

    vec3 water_color = mix(deep_color.rgb, shallow_color.rgb, shallow_mix);
    float fresnel = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 4.0);

    float irregular_shore = shoreline_z
        + sin(water_world_position.x * 0.045 + TIME * 0.12) * 1.8
        + sin(water_world_position.x * 0.12 - TIME * 0.19) * 0.65;
    float shore_distance = abs(water_world_position.z - irregular_shore);
    float shore_band = 1.0 - smoothstep(0.0, max(shoreline_width, 0.001), shore_distance);
    // Broken, moving foam patterns instead of a uniform shoreline stripe.
    float foam_a = sin(water_world_position.x * foam_wave_scale + TIME * 1.35)
        + cos(water_world_position.z * foam_wave_scale * 1.65 - TIME * 0.95);
    float foam_b = sin((water_world_position.x + water_world_position.z) * foam_wave_scale * 0.72 - TIME * 0.65);
    float foam_noise = foam_a * 0.34 + foam_b * 0.32 + 0.5;
    float foam_detail = sin(water_world_position.x * 0.63 - TIME * 1.7)
        * cos(water_world_position.z * 0.51 + TIME * 1.1);
    float broken_foam = smoothstep(0.43, 0.88, foam_noise + foam_detail * 0.28);
    float shoreline_foam = shore_band * broken_foam * 0.62;

    // Fine moving highlights add small ripples between the larger waves.
    float ripple = sin(water_world_position.x * 0.42 + TIME * 1.8)
        * cos(water_world_position.z * 0.36 - TIME * 1.45);
    float fine_ripple = sin(water_world_position.x * 1.15 + water_world_position.z * 0.72 + TIME * 2.1)
        * cos(water_world_position.z * 1.32 - water_world_position.x * 0.38 - TIME * 1.65);
    float glint = smoothstep(0.58, 0.94, fine_ripple * 0.5 + ripple * 0.5);
    float crest = smoothstep(0.23, 0.48, wave_height_value + ripple * 0.045);
    float foam = clamp(shoreline_foam * foam_strength + crest * 0.045, 0.0, 0.72);

    water_color += vec3(0.018, 0.042, 0.052) * (0.5 + 0.5 * ripple);
    water_color += vec3(0.035, 0.075, 0.082) * glint * 0.18;
    ALBEDO = mix(water_color, foam_color.rgb, foam);
    METALLIC = 0.0;
    ROUGHNESS = surface_roughness;
    SPECULAR = reflection_strength;
    EMISSION = water_color * fresnel * 0.08;
}
