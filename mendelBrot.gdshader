shader_type canvas_item;

uniform float time_scale : hint_range(0.1, 2.0) = 0.5;
uniform float kaleidoscope_segments : hint_range(4.0, 32.0) = 12.0;
uniform float pattern_scale : hint_range(0.1, 4.0) = 1.0;
uniform float color_intensity : hint_range(0.5, 2.0) = 1.0;
uniform float fractal_detail : hint_range(1.0, 8.0) = 4.0;
uniform float distortion_strength : hint_range(0.0, 1.0) = 0.2;
uniform float warp_speed : hint_range(0.1, 2.0) = 1.0;

// Hash function for noise
vec2 hash2(vec2 p) {
    p = vec2(dot(p,vec2(127.1,311.7)), dot(p,vec2(269.5,183.3)));
    return -1.0 + 2.0*fract(sin(p)*43758.5453123);
}

// 2D Noise
float noise(vec2 p) {
    const float K1 = 0.366025404;
    const float K2 = 0.211324865;
    vec2 i = floor(p + (p.x+p.y)*K1);
    vec2 a = p - i + (i.x+i.y)*K2;
    vec2 o = step(a.yx,a.xy);
    vec2 b = a - o + K2;
    vec2 c = a - 1.0 + 2.0*K2;
    vec3 h = max(0.5-vec3(dot(a,a), dot(b,b), dot(c,c)), 0.0);
    h = h*h;
    h = h*h;
    return dot(h, vec3(70.0));
}

// Fractal Brownian Motion
float fbm(vec2 p) {
    float value = 0.0;
    float amplitude = 0.5;
    float frequency = 1.0;

    for(float i = 0.0; i < fractal_detail; i++) {
        value += amplitude * noise(p * frequency);
        amplitude *= 0.5;
        frequency *= 2.0;
        p = p * 1.1 + vec2(1.2, 3.4);
    }

    return value;
}

// Clean kaleidoscope effect
vec2 kaleidoscope(vec2 uv, float segments) {
    float angle = atan(uv.y, uv.x);
    float radius = length(uv);

    angle = mod(angle, 2.0 * PI / segments);
    angle = abs(angle - PI / segments);

    return vec2(cos(angle), sin(angle)) * radius;
}

// Subtle distortion effect
vec2 distort(vec2 p, float time) {
    vec2 distort1 = vec2(
        fbm(p * 0.5 + vec2(time * 0.1)),
        fbm(p * 0.5 + vec2(time * -0.1))
    );

    vec2 distort2 = vec2(
        fbm(p * 0.25 + distort1),
        fbm(p * 0.25 + distort1.yx)
    );

    return p + (distort1 + distort2) * distortion_strength;
}

void fragment() {
    // Center and scale UV coordinates
    vec2 uv = (UV - 0.5) * 2.0;
    float time = TIME * time_scale;

    // First create clean kaleidoscope
    vec2 kal = kaleidoscope(uv, kaleidoscope_segments);

    // Then apply subtle distortion
    vec2 warped = distort(kal, time * warp_speed);

    // Generate patterns
    float noise1 = fbm(warped * pattern_scale + time * vec2(0.3, 0.2));
    float noise2 = fbm(warped * pattern_scale * 1.5 - time * vec2(0.2, 0.4));
    float noise3 = fbm(warped * pattern_scale * 0.5 + time * vec2(0.1, -0.3));

    float combined_noise = noise1 * 0.5 + noise2 * 0.3 + noise3 * 0.2;
    combined_noise *= 1.0 + sin(time * 2.0) * 0.3;

    // Color generation
    vec3 color1 = vec3(
        0.5 + 0.5 * sin(combined_noise * 5.0 + time),
        0.5 + 0.5 * sin(combined_noise * 4.0 + time * 1.1),
        0.5 + 0.5 * sin(combined_noise * 3.0 + time * 1.2)
    );

    vec3 color2 = vec3(
        0.5 + 0.5 * sin(combined_noise * 3.0 + time * 1.3),
        0.5 + 0.5 * sin(combined_noise * 5.0 + time * 1.4),
        0.5 + 0.5 * sin(combined_noise * 4.0 + time * 1.5)
    );

    // Color mixing
    float mix_factor = fbm(warped + time * 0.1);
    vec3 final_color = mix(color1, color2, mix_factor);

    // Add pulsing glow
    float glow = exp(-length(uv) * (0.5 + 0.2 * sin(time * 3.0)));
    final_color += vec3(0.1, 0.2, 0.05) * glow;

    // Color adjustment
    final_color = pow(final_color, vec3(1.0 / color_intensity));

    COLOR = vec4(final_color, 1.0);
}