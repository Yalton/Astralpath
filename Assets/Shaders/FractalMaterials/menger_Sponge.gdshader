shader_type spatial;

// Animation and displacement controls
uniform float time_scale : hint_range(0.1, 2.0) = 0.5;
uniform float iteration_count : hint_range(1, 10) = 5;
uniform float fractal_scale : hint_range(0.1, 2.0) = 1.0;
uniform float displacement_strength : hint_range(0.0, 2.0) = 0.5;

// Material controls
uniform vec4 color1 : source_color = vec4(0.1, 0.0, 0.3, 1.0);  // Deep purple
uniform vec4 color2 : source_color = vec4(0.3, 0.0, 0.8, 1.0);  // Medium purple
uniform vec4 color3 : source_color = vec4(0.0, 0.5, 1.0, 1.0);  // Bright blue
uniform vec4 color4 : source_color = vec4(0.0, 1.0, 1.0, 1.0);  // Cyan
uniform float emission_strength : hint_range(0.0, 5.0) = 1.0;
uniform float noise_scale : hint_range(0.1, 10.0) = 5.0;
uniform float noise_strength : hint_range(0.0, 1.0) = 0.5;

varying float displacement_value;
varying vec3 vertex_position;

// Noise functions from previous version remain the same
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

float fbm(vec3 p) {
    float value = 0.0;
    float amplitude = 0.5;
    float frequency = 1.0;
    for(int i = 0; i < 4; i++) {
        value += amplitude * noise(p * frequency);
        amplitude *= 0.5;
        frequency *= 2.0;
    }
    return value;
}

// New Menger-inspired fractal function
vec3 mengerFold(vec3 p) {
    return abs(p) - 1.0;
}

vec3 repetition(vec3 p, float c) {
    return mod(p + 0.5 * c, c) - 0.5 * c;
}

vec3 fractalDisplace(vec3 p) {
    vec3 result = p;
    float time = TIME * time_scale;
    float scale = 1.0;

    // Animate rotation
    float ct = cos(time * 0.5);
    float st = sin(time * 0.5);

    // Rotate XZ
    vec3 temp = result;
    result.x = temp.x * ct - temp.z * st;
    result.z = temp.x * st + temp.z * ct;

    // Rotate XY
    temp = result;
    result.x = temp.x * ct - temp.y * st;
    result.y = temp.x * st + temp.y * ct;

    for(float i = 0.0; i < iteration_count; i++) {
        // Apply cubic folding
        result = mengerFold(result);

        // Scale and rotate
        scale *= fractal_scale;
        result *= scale;

        // Add some variation with repetition
        result = repetition(result, 2.0 + sin(time + i) * 0.5);

        // Add noise influence
        float noise_val = fbm(result * noise_scale * 0.1 + vec3(time * 0.1));
        result += noise_val * noise_strength * vec3(sin(time + i), cos(time - i), sin(time * 0.5));
    }

    return result;
}

void vertex() {
    vec3 original_pos = VERTEX;
    vec3 displaced_pos = fractalDisplace(original_pos);

    displacement_value = length(displaced_pos - original_pos) / (length(original_pos) + 0.0001);
    vertex_position = displaced_pos;

    VERTEX = mix(original_pos, displaced_pos, displacement_strength);

    // Calculate normal with added geometric variation
    float epsilon = 0.01;
    vec3 tangent1 = fractalDisplace(original_pos + vec3(epsilon, 0.0, 0.0)) - displaced_pos;
    vec3 tangent2 = fractalDisplace(original_pos + vec3(0.0, epsilon, 0.0)) - displaced_pos;
    vec3 base_normal = normalize(cross(tangent1, tangent2));

    vec3 noise_normal = normalize(vec3(
        fbm(displaced_pos * noise_scale + vec3(0.0)),
        fbm(displaced_pos * noise_scale + vec3(1.0)),
        fbm(displaced_pos * noise_scale + vec3(2.0))
    ));

    NORMAL = normalize(mix(base_normal, noise_normal, noise_strength));
}

void fragment() {
    float normalized_displacement = clamp(displacement_value * 2.0, 0.0, 3.0);

    // Add cubic pattern to displacement
    vec3 cubic_pattern = floor(vertex_position * 5.0) * 0.2;
    float pattern_influence = fbm(cubic_pattern + vec3(TIME * 0.2));
    normalized_displacement = normalized_displacement * (1.0 + pattern_influence * 0.3);

    // Color calculation with sharp transitions
    vec4 final_color;
    if (normalized_displacement < 1.0) {
        final_color = mix(color1, color2, smoothstep(0.0, 1.0, normalized_displacement));
    } else if (normalized_displacement < 2.0) {
        final_color = mix(color2, color3, smoothstep(1.0, 2.0, normalized_displacement));
    } else {
        final_color = mix(color3, color4, smoothstep(2.0, 3.0, normalized_displacement));
    }

    // Add geometric pattern to color
    final_color.rgb += pattern_influence * 0.2;

    // Material properties with sharper transitions
    ALBEDO = final_color.rgb;
    METALLIC = mix(0.9, 0.1, step(0.5, normalized_displacement));
    ROUGHNESS = mix(0.1, 0.8, step(0.5, normalized_displacement));
    EMISSION = final_color.rgb * emission_strength * pow(normalized_displacement, 2.0);

    // Normal map with geometric influence
    NORMAL_MAP = normalize(vec3(
        pattern_influence,
        pattern_influence * 0.5,
        1.0
    ));
    NORMAL_MAP_DEPTH = mix(0.2, 1.0, step(0.5, normalized_displacement));
}