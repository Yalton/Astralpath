shader_type spatial;

// Animation and displacement controls
uniform float time_scale : hint_range(0.1, 2.0) = 0.5;
uniform float iteration_count : hint_range(1, 10) = 5;
uniform float fractal_scale : hint_range(0.1, 2.0) = 1.0;
uniform float displacement_strength : hint_range(0.0, 2.0) = 0.5;

// Material controls
uniform vec4 color1 : source_color = vec4(0.0, 0.1, 0.3, 1.0);  // Deep blue
uniform vec4 color2 : source_color = vec4(0.2, 0.5, 0.8, 1.0);  // Medium blue
uniform vec4 color3 : source_color = vec4(0.8, 0.2, 0.8, 1.0);  // Purple
uniform vec4 color4 : source_color = vec4(1.0, 0.4, 0.4, 1.0);  // Coral
uniform float emission_strength : hint_range(0.0, 5.0) = 1.0;
uniform float noise_scale : hint_range(0.1, 10.0) = 5.0;
uniform float noise_strength : hint_range(0.0, 1.0) = 0.5;

// Varyings for passing data to fragment shader
varying float displacement_value;
varying vec3 vertex_position;
varying float pattern_value;

// Complex number multiplication
vec2 cmul(vec2 a, vec2 b) {
    return vec2(a.x * b.x - a.y * b.y, a.x * b.y + a.y * b.x);
}

// Quaternion rotation helper
vec3 qrot(vec3 v, float angle) {
    vec3 axis = vec3(0.0, 1.0, 0.0);
    float s = sin(angle);
    float c = cos(angle);
    float oc = 1.0 - c;

    vec3 result;
    result.x = (c + axis.x * axis.x * oc) * v.x + (axis.x * axis.y * oc - axis.z * s) * v.y + (axis.x * axis.z * oc + axis.y * s) * v.z;
    result.y = (axis.y * axis.x * oc + axis.z * s) * v.x + (c + axis.y * axis.y * oc) * v.y + (axis.y * axis.z * oc - axis.x * s) * v.z;
    result.z = (axis.z * axis.x * oc - axis.y * s) * v.x + (axis.z * axis.y * oc + axis.x * s) * v.y + (c + axis.z * axis.z * oc) * v.z;

    return result;
}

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

// Julia Set fractal displacement
vec3 fractalDisplace(vec3 p, out float pattern) {
    vec3 result = p;
    float time = TIME * time_scale;

    // Animate the Julia Set parameters
    vec2 c = vec2(cos(time * 0.5), sin(time * 0.3)) * 0.7;
    float scale = 1.0;
    pattern = 0.0;

    for(float i = 0.0; i < iteration_count; i++) {
        // Rotate point
        result = qrot(result, time * 0.1 + i * 0.05);

        // Apply Julia Set iteration to XY plane
        vec2 z = result.xy;
        z = cmul(z, z) + c;
        result.xy = z;

        // Apply to XZ plane for 3D effect
        z = result.xz;
        z = cmul(z, z) + c * 0.5;
        result.xz = z;

        // Calculate pattern value (replaces orbit trap)
        pattern += exp(-length(result) * 0.2);

        // Scale and apply noise
        scale *= fractal_scale;
        result *= scale;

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

    // Calculate maximum allowed displacement based on original vertex distance from center
    float max_displacement = length(original_pos) * 2.0;  // Adjust this multiplier to control maximum size

    // Smoothly clamp displacement length
    if (displacement_length > max_displacement) {
        float scale = max_displacement / displacement_length;
        // Smooth transition near the limit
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