shader_type canvas_item;

uniform float time_scale : hint_range(0.1, 2.0) = 0.5;
uniform float kaleidoscope_segments : hint_range(4.0, 32.0) = 8.0;
uniform float pattern_scale : hint_range(0.1, 4.0) = 1.0;
uniform float color_intensity : hint_range(0.5, 2.0) = 1.0;
uniform float ring_count : hint_range(1.0, 10.0) = 5.0;
uniform float distortion_strength : hint_range(0.0, 1.0) = 0.2;

// Hash function for noise
vec2 hash2(vec2 p) {
    p = vec2(dot(p,vec2(127.1,311.7)), dot(p,vec2(269.5,183.3)));
    return -1.0 + 2.0*fract(sin(p)*43758.5453123);
}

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

// Enhanced distortion with multiple frequencies
vec2 complex_distort(vec2 p, float time, float strength) {
    // Layer 1: Basic wave distortion
    vec2 wave = vec2(
        sin(p.y * 2.0 + time),
        sin(p.x * 2.0 + time * 1.2)
    );
    
    // Layer 2: Noise-based distortion
    vec2 noise_offset = vec2(
        noise(p * 0.5 + time * vec2(0.1)),
        noise(p * 0.5 + time * vec2(-0.1))
    );
    
    // Layer 3: Spiral distortion
    float angle = atan(p.y, p.x);
    float radius = length(p);
    vec2 spiral = vec2(
        sin(angle * 3.0 + radius * 5.0 + time),
        cos(angle * 2.0 + radius * 4.0 + time * 1.1)
    );
    
    return p + (wave * 0.3 + noise_offset + spiral * 0.2) * strength;
}

// Enhanced mandala pattern with multiple layers
float enhanced_mandala(vec2 uv, float time) {
    float pattern = 0.0;
    float angle = atan(uv.y, uv.x);
    float radius = length(uv);
    
    // Base rotating mandala
    for(float i = 0.0; i < ring_count; i++) {
        float ring_radius = (i + 1.0) / ring_count;
        float ring_width = 0.1 / (i + 1.0);
        
        // Dynamic rotation speeds
        float speed_variation = sin(time * 0.5 + i) * 0.5 + 1.0;
        float angle_offset = time * speed_variation * (1.0 - i / ring_count) * 2.0;
        
        float segments = kaleidoscope_segments * (1.0 + i);
        float segment_angle = mod(angle + angle_offset, 2.0 * PI / segments);
        segment_angle = abs(segment_angle - PI / segments);
        
        // Enhanced radial patterns
        float radial = smoothstep(ring_radius - ring_width, ring_radius, radius) * 
                      smoothstep(ring_radius + ring_width, ring_radius, radius);
        
        // Multiple angular patterns
        float angular1 = sin(segment_angle * segments + time) * 0.5 + 0.5;
        float angular2 = cos(segment_angle * segments * 2.0 - time * 1.5) * 0.5 + 0.5;
        float angular3 = sin(segment_angle * segments * 0.5 + time * 0.7) * 0.5 + 0.5;
        
        // Combine with phase shifts
        pattern += radial * (angular1 * 0.5 + angular2 * 0.3 + angular3 * 0.2) * (1.0 - i / ring_count);
    }
    
    // Add fractal detail
    vec2 fractal_uv = vec2(cos(angle), sin(angle)) * radius;
    float fractal = noise(fractal_uv * 10.0 + time * 0.1);
    
    return pattern + fractal * 0.2;
}

void fragment() {
    vec2 uv = (UV - 0.5) * 2.0;
    float time = TIME * time_scale;
    
    // Apply multiple layers of distortion
    vec2 dist_uv1 = complex_distort(uv, time, distortion_strength);
    vec2 dist_uv2 = complex_distort(uv, time * 1.5, distortion_strength * 0.7);
    
    // Generate patterns with different distortions
    float pattern1 = enhanced_mandala(dist_uv1, time);
    float pattern2 = enhanced_mandala(dist_uv2, time * 0.7);
    
    // Blend patterns
    float final_pattern = mix(pattern1, pattern2, sin(time) * 0.5 + 0.5);
    
    // Dynamic color generation
    vec3 color1 = vec3(
        0.5 + 0.5 * sin(final_pattern * 5.0 + time),
        0.5 + 0.5 * sin(final_pattern * 4.0 + time * 1.1),
        0.5 + 0.5 * sin(final_pattern * 3.0 + time * 1.2)
    );
    
    vec3 color2 = vec3(
        0.5 + 0.5 * sin(final_pattern * 3.0 + time * 1.3 + 2.0),
        0.5 + 0.5 * sin(final_pattern * 5.0 + time * 1.4 + 4.0),
        0.5 + 0.5 * sin(final_pattern * 4.0 + time * 1.5 + 6.0)
    );
    
    // Dynamic color mixing
    float radius = length(uv);
    float mix_factor = sin(radius * 5.0 - time + final_pattern * 3.0) * 0.5 + 0.5;
    vec3 final_color = mix(color1, color2, mix_factor);
    
    // Add multiple layers of effects
    float center_glow = exp(-radius * 3.0) * (0.5 + 0.5 * sin(time * 2.0));
    final_color += vec3(0.2, 0.1, 0.3) * center_glow;
    
    float rings = sin(radius * 10.0 + final_pattern * 5.0) * 0.5 + 0.5;
    final_color += rings * 0.1;
    
    // Add pulsing highlights based on pattern
    float pulse = sin(final_pattern * 10.0 + time * 3.0) * 0.5 + 0.5;
    final_color += vec3(0.1, 0.05, 0.15) * pulse;
    
    // Color adjustment
    final_color = pow(final_color, vec3(1.0 / color_intensity));
    
    COLOR = vec4(final_color, 1.0);
}