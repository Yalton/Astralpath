shader_type spatial;

// Animation controls
uniform float morph_speed : hint_range(0.1, 2.0) = 0.5;
uniform float morph_intensity : hint_range(0.0, 2.0) = 1.0;
uniform vec4 shape1_color : source_color = vec4(0.3, 0.5, 0.9, 1.0);
uniform vec4 shape2_color : source_color = vec4(0.9, 0.3, 0.5, 1.0);
uniform float emission_strength : hint_range(0.0, 5.0) = 1.0;

varying vec3 vertex_position;
varying float morph_factor;

// Noise functions
vec3 hash(vec3 p) {
    p = vec3(dot(p, vec3(127.1, 311.7, 74.7)),
             dot(p, vec3(269.5, 183.3, 246.1)),
             dot(p, vec3(113.5, 271.9, 124.6)));
    return -1.0 + 2.0 * fract(sin(p) * 43758.5453123);
}

float noise(vec3 p) {
    vec3 i = floor(p);
    vec3 f = fract(p);
    vec3 u = f * f * (3.0 - 2.0 * f);

    return mix(mix(mix(dot(hash(i + vec3(0.0, 0.0, 0.0)), f - vec3(0.0, 0.0, 0.0)),
                      dot(hash(i + vec3(1.0, 0.0, 0.0)), f - vec3(1.0, 0.0, 0.0)), u.x),
                  mix(dot(hash(i + vec3(0.0, 1.0, 0.0)), f - vec3(0.0, 1.0, 0.0)),
                      dot(hash(i + vec3(1.0, 1.0, 0.0)), f - vec3(1.0, 1.0, 0.0)), u.x), u.y),
              mix(mix(dot(hash(i + vec3(0.0, 0.0, 1.0)), f - vec3(0.0, 0.0, 1.0)),
                      dot(hash(i + vec3(1.0, 0.0, 1.0)), f - vec3(1.0, 0.0, 1.0)), u.x),
                  mix(dot(hash(i + vec3(0.0, 1.0, 1.0)), f - vec3(0.0, 1.0, 1.0)),
                      dot(hash(i + vec3(1.0, 1.0, 1.0)), f - vec3(1.0, 1.0, 1.0)), u.x), u.y), u.z);
}

// Shape transformation functions
vec3 sphere_shape(vec3 p, float radius) {
    return normalize(p) * radius;
}

vec3 cube_shape(vec3 p, float size) {
    return sign(p) * size;
}

vec3 torus_shape(vec3 p, float major_radius, float minor_radius) {
    float len = length(p.xz);
    vec3 result = p;
    result.xz = normalize(p.xz) * major_radius;
    result.y *= minor_radius;
    return result;
}

vec3 calculate_morph(vec3 p, vec3 norm) {
    float time = TIME * morph_speed;

    // Create base shapes
    vec3 shape1 = sphere_shape(p, 1.0);
    vec3 shape2 = cube_shape(p, 0.8);
    vec3 shape3 = torus_shape(p, 1.2, 0.3);

    // Calculate morphing factors
    float morph1 = sin(time) * 0.5 + 0.5;
    float morph2 = sin(time + 2.094) * 0.5 + 0.5; // 2.094 = 2π/3
    float morph3 = sin(time + 4.189) * 0.5 + 0.5; // 4.189 = 4π/3

    // Add noise to the morphing
    vec3 noise_pos = p * 2.0 + vec3(time * 0.3);
    float noise_val = noise(noise_pos);

    // Combine shapes
    vec3 result = mix(shape1, shape2, morph1);
    result = mix(result, shape3, morph2);

    // Add noise-based displacement
    result += noise_val * morph_intensity * norm;

    return result;
}

void vertex() {
    // Store original position and normal for calculations
    vec3 original_pos = VERTEX;
    vec3 original_norm = NORMAL;

    // Calculate morphed position
    vec3 morphed_pos = calculate_morph(original_pos, original_norm);

    // Apply morphing with smooth transition
    float transition = (sin(TIME * morph_speed) * 0.5 + 0.5);
    VERTEX = mix(original_pos, morphed_pos, morph_intensity);

    // Store values for fragment shader
    vertex_position = VERTEX;
    morph_factor = transition;
}

void fragment() {
    // Calculate color based on morph factor
    vec4 color = mix(shape1_color, shape2_color, morph_factor);

    // Add some variation based on position
    float noise_val = noise(vertex_position * 2.0 + vec3(TIME * 0.2));
    color.rgb += noise_val * 0.2;

    // Apply material properties
    ALBEDO = color.rgb;
    METALLIC = 0.3 + morph_factor * 0.4;
    ROUGHNESS = 0.2 + noise_val * 0.3;
    EMISSION = color.rgb * emission_strength * (0.5 + morph_factor * 0.5);
}