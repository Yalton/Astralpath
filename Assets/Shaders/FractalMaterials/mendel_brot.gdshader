shader_type spatial;

// Animation and displacement controls
uniform float time_scale : hint_range(0.1, 2.0) = 0.5;
uniform float iteration_count : hint_range(1, 40) = 20;
uniform float fractal_scale : hint_range(0.1, 2.0) = 1.0;
uniform float displacement_strength : hint_range(0.0, 2.0) = 0.5;

// Material controls
uniform vec4 color1 : source_color = vec4(0.0, 0.0, 0.2, 1.0);  // Deep blue
uniform vec4 color2 : source_color = vec4(0.2, 0.0, 0.5, 1.0);  // Purple
uniform vec4 color3 : source_color = vec4(0.8, 0.0, 0.8, 1.0);  // Magenta
uniform vec4 color4 : source_color = vec4(1.0, 0.6, 0.0, 1.0);  // Orange
uniform float emission_strength : hint_range(0.0, 5.0) = 1.0;
uniform float noise_scale : hint_range(0.1, 10.0) = 5.0;
uniform float noise_strength : hint_range(0.0, 1.0) = 0.5;

varying float displacement_value;
varying vec3 vertex_position;
varying float iteration_value;

// Complex number operations
vec2 cmul(vec2 a, vec2 b) {
    return vec2(a.x * b.x - a.y * b.y, a.x * b.y + a.y * b.x);
}

vec2 csqr(vec2 z) {
    return vec2(z.x * z.x - z.y * z.y, 2.0 * z.x * z.y);
}

// Noise functions (kept from original)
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

// Mandelbrot iteration function
float mandelbrot(vec2 c, out float iterations) {
    vec2 z = vec2(0.0);
    iterations = 0.0;

    for(float i = 0.0; i < iteration_count; i++) {
        z = csqr(z) + c;

        if(dot(z, z) > 4.0) {
            iterations = i;
            return 0.0;
        }
    }

    iterations = iteration_count;
    return 1.0;
}

vec3 fractalDisplace(vec3 p, out float iter_val) {
    vec3 result = p;
    float time = TIME * time_scale;

    // Rotate the coordinates
	float angle = time * 0.5;
	float c = cos(angle);
	float s = sin(angle);
	mat2 rot = mat2(vec2(c, -s), vec2(s, c)); // Corrected mat2 construction
	result.xz = rot * result.xz;

    // Get mandelbrot value for both XY and XZ planes
    float iter_xy, iter_xz;
    float m1 = mandelbrot(result.xy * 2.0, iter_xy);
    float m2 = mandelbrot(result.xz * 2.0, iter_xz);

    // Combine iteration values
    iter_val = (iter_xy + iter_xz) * 0.5;

    // Create displacement based on mandelbrot values
    float displacement = (m1 + m2) * 0.5;
    result *= 1.0 + displacement * fractal_scale;

    // Add noise variation
    float noise_val = fbm(result * noise_scale + vec3(time * 0.1));
    result += noise_val * noise_strength;

    return result;
}

void vertex() {
    vec3 original_pos = VERTEX;
    float iter_val;
    vec3 displaced_pos = fractalDisplace(original_pos, iter_val);

    // Calculate displacement vector
    vec3 displacement = displaced_pos - original_pos;
    float displacement_length = length(displacement);

    // Limit maximum displacement
    float max_displacement = length(original_pos) * 2.0;
    if (displacement_length > max_displacement) {
        float scale = max_displacement / displacement_length;
        scale = smoothstep(0.0, 1.0, scale);
        displaced_pos = original_pos + displacement * scale;
    }

    displacement_value = length(displaced_pos - original_pos) / (length(original_pos) + 0.0001);
    vertex_position = displaced_pos;
    iteration_value = iter_val / iteration_count;

    VERTEX = mix(original_pos, displaced_pos, displacement_strength);

    // Calculate normal
    float epsilon = 0.01;
    float temp_iter;
    vec3 tangent1 = fractalDisplace(original_pos + vec3(epsilon, 0.0, 0.0), temp_iter) - displaced_pos;
    vec3 tangent2 = fractalDisplace(original_pos + vec3(0.0, epsilon, 0.0), temp_iter) - displaced_pos;
    NORMAL = normalize(cross(tangent1, tangent2));
}

void fragment() {
    // Use iteration value for color transitions
    float color_factor = iteration_value;

    // Add some noise variation
    float noise_val = fbm(vertex_position * noise_scale + vec3(TIME * 0.2));
    color_factor = color_factor * (1.0 + noise_val * 0.3);

    // Color calculation with smooth transitions
    vec4 final_color;
    if (color_factor < 0.33) {
        final_color = mix(color1, color2, smoothstep(0.0, 0.33, color_factor));
    } else if (color_factor < 0.66) {
        final_color = mix(color2, color3, smoothstep(0.33, 0.66, color_factor));
    } else {
        final_color = mix(color3, color4, smoothstep(0.66, 1.0, color_factor));
    }

    // Add displacement influence
    final_color.rgb *= 1.0 + displacement_value * 0.5;

    // Material properties
    ALBEDO = final_color.rgb;
    METALLIC = 0.8 - iteration_value * 0.6;
    ROUGHNESS = iteration_value * 0.8;
    EMISSION = final_color.rgb * emission_strength * (1.0 - iteration_value);
}