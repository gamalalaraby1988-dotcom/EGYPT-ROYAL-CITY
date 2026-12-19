shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;

// Subtle beach-edge variation that follows the same animated shoreline as the water.
void vertex() {
    float shore_offset = sin(VERTEX.x * 0.045) * 1.8
        + sin(VERTEX.x * 0.12) * 0.65;
    float edge_factor = smoothstep(12.0, 20.5, VERTEX.z);
    VERTEX.z += shore_offset * edge_factor;
}

void fragment() {
    ALBEDO = vec3(0.78, 0.68, 0.49);
    ROUGHNESS = 0.96;
}
