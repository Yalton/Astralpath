shader_type spatial;

// Animation and displacement controls
uniform float time_scale : hint_range(0.1, 2.0) = 0.5;
uniform float iteration_count : hint_range(1, 10) = 5;
uniform float fractal_scale : hint_range(0.1, 2.0) = 1.0;
uniform float displacement_strength : hint_range(0.0, 2.0) = 0.5;

// Material controls
uniform vec4 color1 : source_color = vec4(1.0, 0.1, 0.1, 1.0);
uniform vec4 color2 : source_color = vec4(0.1, 1.0, 0.1, 1.0);
uniform vec4 color3 : source_color = vec4(0.1, 0.1, 1.0, 1.0);
uniform vec4 color4 : source_color = vec4(1.0, 1.0, 0.1, 1.0);
uniform float emission_strength : hint_range(0.0, 5.0) = 1.0;
uniform float noise_scale : hint_range(0.1, 10.0) = 5.0;
uniform float noise_strength : hint_range(0.0, 1.0) = 0.5;

// Store values for fragment shader
varying float displacement_value;
varying vec3 vertex_position;

// Hash function for noise
vec3 hash(vec3 p) {
    p = vec3(dot(p, vec3(127.1, 311.7, 74.7)),
             dot(p, vec3(269.5, 183.3, 246.1)),
             dot(p, vec3(113.5, 271.9, 124.6)));
    return -1.0 + 2.0 * fract(sin(p) * 43758.5453123);
}

// 3D Noise function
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

// Fractal Brownian Motion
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

vec3 rotate3D(vec3 p, float time) {
    float c = cos(time);
    float s = sin(time);

    vec3 rotX = vec3(
        p.x,
        p.y * c - p.z * s,
        p.y * s + p.z * c
    );

    vec3 rotY = vec3(
        rotX.x * c + rotX.z * s,
        rotX.y,
        -rotX.x * s + rotX.z * c
    );

    return rotY;
}

vec3 fractalDisplace(vec3 p) {
    vec3 result = p;
    float time = TIME * time_scale;

    for(float i = 0.0; i < iteration_count; i++) {
        result = rotate3D(result, time + i * 0.1);

        float r = length(result);
        float theta = atan(result.y, result.x);
        float phi = acos(result.z / (r + 0.0001));

        float noise_influence = fbm(result * noise_scale + vec3(time * 0.1));
        float new_r = r + (sin(theta * 3.0 + time) * cos(phi * 2.0 + time) + noise_influence) * displacement_strength;

        result = vec3(
            new_r * sin(phi) * cos(theta),
            new_r * sin(phi) * sin(theta),
            new_r * cos(phi)
        );

        result *= fractal_scale;
    }

    return result;
}

void vertex() {
    vec3 original_pos = VERTEX;
    vec3 displaced_pos = fractalDisplace(original_pos);

    displacement_value = length(displaced_pos - original_pos) / (length(original_pos) + 0.0001);
    vertex_position = displaced_pos;

    VERTEX = mix(original_pos, displaced_pos, displacement_strength);

    // Calculate normal with noise influence
    float epsilon = 0.01;
    vec3 tangent1 = fractalDisplace(original_pos + vec3(epsilon, 0.0, 0.0)) - displaced_pos;
    vec3 tangent2 = fractalDisplace(original_pos + vec3(0.0, epsilon, 0.0)) - displaced_pos;
    vec3 base_normal = normalize(cross(tangent1, tangent2));

    // Add noise to normal
    vec3 noise_normal = normalize(vec3(
        fbm(displaced_pos * noise_scale + vec3(0.0)),
        fbm(displaced_pos * noise_scale + vec3(1.0)),
        fbm(displaced_pos * noise_scale + vec3(2.0))
    ));

    NORMAL = normalize(mix(base_normal, noise_normal, noise_strength));
}

void fragment() {
    float normalized_displacement = clamp(displacement_value * 2.0, 0.0, 3.0);

    // Dynamic noise based on position and time
    float dynamic_noise = fbm(vertex_position * noise_scale + vec3(TIME * 0.2));
    normalized_displacement = normalized_displacement * (1.0 + dynamic_noise * 0.3);

    // Color calculation
    vec4 final_color;
    if (normalized_displacement < 1.0) {
        final_color = mix(color1, color2, normalized_displacement);
    } else if (normalized_displacement < 2.0) {
        final_color = mix(color2, color3, normalized_displacement - 1.0);
    } else {
        final_color = mix(color3, color4, normalized_displacement - 2.0);
    }

    // Add noise variation to color
    final_color.rgb += dynamic_noise * 0.2;

    // Apply material properties
    ALBEDO = final_color.rgb;
    METALLIC = mix(0.8, 0.2, normalized_displacement);
    ROUGHNESS = mix(0.1, 0.9, pow(normalized_displacement, 2.0));
    EMISSION = final_color.rgb * emission_strength * pow(normalized_displacement, 3.0);

    // Normal map variation
    NORMAL_MAP = normalize(vec3(
        dynamic_noise,
        dynamic_noise * 0.5,
        1.0
    ));
    NORMAL_MAP_DEPTH = mix(0.2, 1.0, normalized_displacement);
}