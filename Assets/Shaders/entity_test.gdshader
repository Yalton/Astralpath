shader_type spatial;
render_mode blend_mix, depth_draw_always, cull_back;

// Fractal controls
uniform float fractal_scale : hint_range(0.1, 5.0) = 1.0;
uniform float time_scale : hint_range(0.0, 2.0) = 0.5;
uniform int iteration_count : hint_range(1, 8) = 4;
uniform float pattern_strength : hint_range(0.0, 1.0) = 0.5;

// Material blend controls
uniform float opacity : hint_range(0.0, 1.0) = 0.5;
uniform float metallic_influence : hint_range(0.0, 1.0) = 0.3;
uniform float roughness_influence : hint_range(0.0, 1.0) = 0.3;
uniform float emission_strength : hint_range(0.0, 2.0) = 0.5;
uniform vec4 emission_tint : source_color = vec4(1.0, 0.7, 0.3, 1.0);

varying float pattern_value;
varying vec3 world_pos;

// Hash function for noise
vec3 hash33(vec3 p) {
    p = vec3(
        dot(p, vec3(127.1, 311.7, 74.7)),
        dot(p, vec3(269.5, 183.3, 246.1)),
        dot(p, vec3(113.5, 271.9, 124.6))
    );
    return -1.0 + 2.0 * fract(sin(p) * 43758.5453123);
}

// 3D Voronoi noise
float voronoi(vec3 p) {
    vec3 i = floor(p);
    vec3 f = fract(p);

    float min_dist = 1.0;

    for(int z = -1; z <= 1; z++) {
        for(int y = -1; y <= 1; y++) {
            for(int x = -1; x <= 1; x++) {
                vec3 neighbor = vec3(float(x), float(y), float(z));
                vec3 point = hash33(i + neighbor);
                point = 0.5 + 0.5 * sin(TIME * time_scale + 6.2831 * point);

                vec3 diff = neighbor + point - f;
                float dist = length(diff);
                min_dist = min(min_dist, dist);
            }
        }
    }

    return min_dist;
}

// Rotate vector around Y axis
vec3 rotateY(vec3 p, float angle) {
    float c = cos(angle);
    float s = sin(angle);
    return vec3(
        p.x * c - p.z * s,
        p.y,
        p.x * s + p.z * c
    );
}

// Rotate vector around X axis
vec3 rotateX(vec3 p, float angle) {
    float c = cos(angle);
    float s = sin(angle);
    return vec3(
        p.x,
        p.y * c - p.z * s,
        p.y * s + p.z * c
    );
}

// Fractal pattern generation
float fractalPattern(vec3 p) {
    float value = 0.0;
    float amplitude = 0.5;
    vec3 shift = vec3(0.0);

    for(int i = 0; i < iteration_count; i++) {
        // Rotate position for each iteration
        float angle = TIME * time_scale * (float(i) * 0.1 + 1.0);
        p = rotateY(p, angle);
        p = rotateX(p, angle * 0.5);

        value += amplitude * voronoi(p * fractal_scale + shift);

        shift += vec3(1.7, 2.1, 1.3);
        amplitude *= 0.5;
        p *= 2.0;
    }

    return value;
}

void vertex() {
    world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
    pattern_value = fractalPattern(world_pos);

    // Subtle vertex displacement
    float displacement = pattern_value * pattern_strength * 0.1;
    VERTEX += NORMAL * displacement;
}

void fragment() {
    // Calculate base pattern influence
    float pattern = pattern_value;
    pattern = 1.0 - abs(fract(pattern * 2.0) - 0.5) * 2.0;
    pattern = smoothstep(0.0, 1.0, pattern);

    // Preserve the original material color
    vec3 base_color = ALBEDO;

    // More subtle color modification that preserves the original tone
    float luminance = dot(base_color, vec3(0.299, 0.587, 0.114));
    vec3 pattern_color = mix(base_color, base_color * (1.0 + luminance), pattern * pattern_strength);
    ALBEDO = pattern_color;

    // Modify material properties
    METALLIC = mix(METALLIC, pattern, metallic_influence);
    ROUGHNESS = mix(ROUGHNESS, 1.0 - pattern, roughness_influence);

    // Add emission based on pattern
    EMISSION = emission_tint.rgb * pattern * emission_strength;

    // Control opacity
    ALPHA = mix(1.0, pattern, opacity);
}