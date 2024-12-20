shader_type spatial;

// Animation and displacement controls
uniform float time_scale : hint_range(0.1, 2.0) = 0.5;
uniform float iteration_count : hint_range(1, 10) = 5;
uniform float fractal_scale : hint_range(0.1, 2.0) = 1.0;
uniform float displacement_strength : hint_range(0.0, 2.0) = 0.5;

// Material controls
uniform vec4 color1 : source_color = vec4(0.5, 0.0, 0.5, 1.0);  // Purple
uniform vec4 color2 : source_color = vec4(0.0, 0.5, 0.5, 1.0);  // Teal
uniform vec4 color3 : source_color = vec4(0.5, 0.5, 0.0, 1.0);  // Gold
uniform vec4 color4 : source_color = vec4(0.8, 0.2, 0.2, 1.0);  // Red
uniform float emission_strength : hint_range(0.0, 5.0) = 1.0;
uniform float noise_scale : hint_range(0.1, 10.0) = 5.0;
uniform float noise_strength : hint_range(0.0, 1.0) = 0.5;

varying float displacement_value;
varying vec3 vertex_position;
varying float pattern_value;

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

// Complex number operations
vec2 cmul(vec2 a, vec2 b) {
    return vec2(a.x * b.x - a.y * b.y, a.x * b.y + a.y * b.x);
}

vec2 cdiv(vec2 a, vec2 b) {
    float denom = b.x * b.x + b.y * b.y;
    return vec2(
        (a.x * b.x + a.y * b.y) / denom,
        (a.y * b.x - a.x * b.y) / denom
    );
}

// Newton iteration for z³ - 1 = 0
vec2 newton_iterate(vec2 z) {
    // Calculate z³
    vec2 z2 = cmul(z, z);
    vec2 z3 = cmul(z2, z);

    // Calculate (z³ - 1) / (3z²)
    vec2 numerator = vec2(z3.x - 1.0, z3.y);
    vec2 denominator = vec2(3.0 * z2.x, 3.0 * z2.y);

    vec2 quotient = cdiv(numerator, denominator);
    return vec2(z.x - quotient.x, z.y - quotient.y);
}

vec3 fractalDisplace(vec3 p, out float pattern) {
    vec3 result = p;
    float time = TIME * time_scale;
    pattern = 0.0;

    // Animate rotation
    float ct = cos(time * 0.3);
    float st = sin(time * 0.3);

    for(float i = 0.0; i < iteration_count; i++) {
        // Apply Newton iteration to XY plane
        result.xy = newton_iterate(result.xy);

        // Rotate point
        vec3 temp = result;
        result.x = temp.x * ct - temp.z * st;
        result.z = temp.x * st + temp.z * ct;

        // Apply Newton iteration to XZ plane for 3D effect
        result.xz = newton_iterate(result.xz);

        // Calculate pattern value based on convergence
        vec2 root_dist1 = result.xy - vec2(1.0, 0.0);
        vec2 root_dist2 = result.xy - vec2(-0.5, 0.866);
        vec2 root_dist3 = result.xy - vec2(-0.5, -0.866);
        float min_dist = min(length(root_dist1), min(length(root_dist2), length(root_dist3)));
        pattern += exp(-min_dist * 5.0);

        // Scale and add noise
        result *= fractal_scale;
        float noise_val = fbm(result * noise_scale * 0.1 + vec3(time * 0.1));
        result += noise_val * noise_strength * vec3(sin(time + i), cos(time - i), sin(time * 0.5));
    }

    pattern /= iteration_count;
    return result;
}

void vertex() {
    vec3 original_pos = VERTEX;
    float pattern;
    vec3 displaced_pos = fractalDisplace(original_pos, pattern);

    // Calculate displacement vector
    vec3 displacement = displaced_pos - original_pos;
    float displacement_length = length(displacement);

    // Calculate maximum allowed displacement
    float max_displacement = length(original_pos) * 2.0;

    // Smoothly clamp displacement length
    if (displacement_length > max_displacement) {
        float scale = max_displacement / displacement_length;
        scale = smoothstep(0.0, 1.0, scale);
        displaced_pos = original_pos + displacement * scale;
    }

    displacement_value = length(displaced_pos - original_pos) / (length(original_pos) + 0.0001);
    vertex_position = displaced_pos;
    pattern_value = pattern;

    VERTEX = mix(original_pos, displaced_pos, displacement_strength);

    // Calculate normal with added variation
    float epsilon = 0.01;
    float temp_pattern;
    vec3 tangent1 = fractalDisplace(original_pos + vec3(epsilon, 0.0, 0.0), temp_pattern) - displaced_pos;
    vec3 tangent2 = fractalDisplace(original_pos + vec3(0.0, epsilon, 0.0), temp_pattern) - displaced_pos;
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

    // Use pattern value for additional variation
    float pattern_influence = pattern_value + fbm(vertex_position * noise_scale + vec3(TIME * 0.2));
    normalized_displacement = normalized_displacement * (1.0 + pattern_influence * 0.3);

    // Color calculation with smooth transitions
    vec4 final_color;
    if (normalized_displacement < 1.0) {
        final_color = mix(color1, color2, smoothstep(0.0, 1.0, normalized_displacement));
    } else if (normalized_displacement < 2.0) {
        final_color = mix(color2, color3, smoothstep(1.0, 2.0, normalized_displacement));
    } else {
        final_color = mix(color3, color4, smoothstep(2.0, 3.0, normalized_displacement));
    }

    // Add pattern influence to color
    final_color.rgb = mix(final_color.rgb, final_color.rgb * 1.5, pattern_influence);

    // Material properties
    ALBEDO = final_color.rgb;
    METALLIC = mix(0.8, 0.2, pattern_influence);
    ROUGHNESS = mix(0.1, 0.8, pow(pattern_influence, 2.0));
    EMISSION = final_color.rgb * emission_strength * pow(pattern_influence, 2.0);

    // Normal map with swirling influence
    NORMAL_MAP = normalize(vec3(
        pattern_influence * cos(TIME),
        pattern_influence * sin(TIME),
        1.0
    ));
    NORMAL_MAP_DEPTH = mix(0.2, 1.0, pattern_influence);
}