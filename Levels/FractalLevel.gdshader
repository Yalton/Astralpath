shader_type sky;

// Base colors and atmosphere
uniform vec4 sky_color : source_color = vec4(0.1, 0.2, 0.4, 1.0);
uniform vec4 horizon_color : source_color = vec4(0.2, 0.4, 0.6, 1.0);
uniform vec4 glow_color : source_color = vec4(0.4, 0.6, 0.8, 1.0);

// Pattern controls
uniform float pattern_scale : hint_range(0.1, 10.0) = 2.0;
uniform float pattern_speed : hint_range(0.0, 2.0) = 0.2;
uniform float fractal_iterations : hint_range(1.0, 8.0) = 4.0;
uniform float fractal_lacunarity : hint_range(1.0, 4.0) = 2.0;
uniform float fractal_gain : hint_range(0.1, 1.0) = 0.5;

// Atmosphere controls
uniform float horizon_blur : hint_range(0.0, 1.0) = 0.1;
uniform float glow_strength : hint_range(0.0, 2.0) = 0.5;
uniform float pattern_strength : hint_range(0.0, 1.0) = 0.3;

// Additional effects
uniform float swirl_speed : hint_range(-2.0, 2.0) = 0.1;
uniform float swirl_intensity : hint_range(0.0, 2.0) = 0.5;
uniform bool enable_stars = true;
uniform float star_intensity : hint_range(0.0, 2.0) = 0.5;

// Noise functions
vec3 hash33(vec3 p3) {
    p3 = fract(p3 * vec3(443.897, 441.423, 437.195));
    p3 += dot(p3, p3.yxz + 19.19);
    return -1.0 + 2.0 * fract(vec3(
        (p3.x + p3.y) * p3.z,
        (p3.x + p3.z) * p3.y,
        (p3.y + p3.z) * p3.x
    ));
}

float value_noise(vec3 p) {
    vec3 i = floor(p);
    vec3 f = fract(p);
    f = f * f * (3.0 - 2.0 * f);

    float n = mix(
        mix(mix(dot(hash33(i), f),
                dot(hash33(i + vec3(1,0,0)), f - vec3(1,0,0)), f.x),
            mix(dot(hash33(i + vec3(0,1,0)), f - vec3(0,1,0)),
                dot(hash33(i + vec3(1,1,0)), f - vec3(1,1,0)), f.x), f.y),
        mix(mix(dot(hash33(i + vec3(0,0,1)), f - vec3(0,0,1)),
                dot(hash33(i + vec3(1,0,1)), f - vec3(1,0,1)), f.x),
            mix(dot(hash33(i + vec3(0,1,1)), f - vec3(0,1,1)),
                dot(hash33(i + vec3(1,1,1)), f - vec3(1,1,1)), f.x), f.y), f.z);

    return n * 0.5 + 0.5;
}

float fbm(vec3 p) {
    float value = 0.0;
    float amplitude = 0.5;
    float frequency = 1.0;

    for(float i = 0.0; i < fractal_iterations; i++) {
        value += amplitude * value_noise(p * frequency);
        frequency *= fractal_lacunarity;
        amplitude *= fractal_gain;
    }

    return value;
}

float star_field(vec3 p) {
    float n = value_noise(p * 100.0);
    return smoothstep(0.95, 1.0, n) * star_intensity;
}

void sky() {
    // Get view direction
    vec3 view_dir = EYEDIR;

    // Calculate base atmosphere gradient
    float height = view_dir.y * 0.5 + 0.5;
    height = smoothstep(0.0, horizon_blur + 0.1, height);

    // Get time-based position for animation
    float time = TIME * pattern_speed;
    vec3 pos = view_dir * pattern_scale;
    pos.xz += vec2(cos(time), sin(time)) * swirl_intensity;

    // Calculate fractal pattern
    float pattern = fbm(pos + vec3(time * swirl_speed));

    // Add swirling motion
    float swirl = fbm(pos * 0.5 + vec3(time * 0.2));
    pattern = mix(pattern, swirl, swirl_intensity * 0.5);

    // Mix colors based on height and pattern
    vec3 color = mix(horizon_color.rgb, sky_color.rgb, height);
    color = mix(color, glow_color.rgb, pattern * pattern_strength);

    // Add glow near horizon
    float horizon_glow = pow(1.0 - abs(view_dir.y), 4.0) * glow_strength;
    color += glow_color.rgb * horizon_glow;

    // Add stars if enabled
    if (enable_stars) {
        float stars = star_field(view_dir);
        color += stars * step(height, 0.9);
    }

    // Output final color
    COLOR = color;
}