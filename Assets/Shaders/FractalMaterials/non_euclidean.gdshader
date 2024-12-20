shader_type spatial;

// Space distortion controls
uniform float distortion_strength : hint_range(0.0, 2.0) = 1.0;
uniform float warp_speed : hint_range(0.0, 2.0) = 0.5;
uniform float space_curvature : hint_range(-2.0, 2.0) = 1.0;
uniform float hyperbolic_scale : hint_range(0.1, 5.0) = 1.0;

// Visual controls
uniform vec4 color1 : source_color = vec4(0.1, 0.2, 0.8, 1.0);
uniform vec4 color2 : source_color = vec4(0.8, 0.1, 0.5, 1.0);
uniform float emission_strength : hint_range(0.0, 5.0) = 1.0;

varying vec3 vertex_position;
varying float distortion_factor;

// Complex number operations (defined first)
vec2 complex_mul(vec2 a, vec2 b) {
    return vec2(a.x * b.x - a.y * b.y, a.x * b.y + a.y * b.x);
}

vec2 complex_div(vec2 a, vec2 b) {
    float denom = dot(b, b);
    return vec2(dot(a, b), a.y * b.x - a.x * b.y) / denom;
}

// Helper function for hyperbolic rotation
vec2 hyperbolic_rotate(vec2 p, float angle) {
    float c = cos(angle);
    float s = sin(angle);
    float denom = 1.0 + 2.0 * p.x * c + dot(p, p);
    return vec2(
        (p.x * (1.0 + c) + s * p.y) / denom,
        (p.y * (1.0 - c) + s * p.x) / denom
    );
}

// Poincaré disk model transformation
vec3 poincare_transform(vec3 p) {
    float r = length(p);
    float factor = 2.0 / (1.0 + r * r);
    return p * factor;
}

// Möbius transformation
vec2 mobius_transform(vec2 p, float time) {
    vec2 a = vec2(cos(time), sin(time));
    vec2 b = vec2(-sin(time), cos(time)) * 0.5;
    vec2 c = vec2(sin(time), -cos(time)) * 0.2;
    vec2 d = vec2(cos(time), -sin(time)) * 0.3;

    vec2 numerator = complex_mul(p, a) + b;
    vec2 denominator = complex_mul(p, c) + d;
    return complex_div(numerator, denominator);
}

// Space warping function
vec3 warp_space(vec3 p) {
    float time = TIME * warp_speed;

    // Apply hyperbolic rotation
    vec2 p_rotated = hyperbolic_rotate(p.xy, time);
    p.xy = p_rotated;

    // Apply Poincaré disk transformation
    vec3 p_poincare = poincare_transform(p);

    // Apply Möbius transformation to XY and XZ planes
    vec2 p_mobius_xy = mobius_transform(p.xy, time * 0.7);
    vec2 p_mobius_xz = mobius_transform(p.xz, time * 0.5);

    p.xy = mix(p.xy, p_mobius_xy, space_curvature);
    p.xz = mix(p.xz, p_mobius_xz, space_curvature);

    // Add hyperbolic curvature
    float r = length(p);
    float hyperbolic_factor = tanh(r * hyperbolic_scale);
    p *= hyperbolic_factor / max(r, 0.0001);

    return p;
}

void vertex() {
    // Get the original position in model space
    vec3 original_pos = VERTEX;

    // Apply space warping
    vec3 warped_pos = warp_space(original_pos);

    // Calculate distortion factor
    distortion_factor = length(warped_pos - original_pos) / length(original_pos);

    // Apply final position with strength control
    VERTEX = mix(original_pos, warped_pos, distortion_strength);
    vertex_position = VERTEX;

    // Update normal based on local space distortion
    vec3 small_step = vec3(0.01, 0.0, 0.0);
    vec3 tangent = warp_space(original_pos + small_step) - warp_space(original_pos);
    vec3 bitangent = warp_space(original_pos + small_step.yxy) - warp_space(original_pos);
    NORMAL = normalize(cross(tangent, bitangent));
}

void fragment() {
    // Calculate base color based on distortion
    vec4 color = mix(color1, color2, distortion_factor);

    // Add position-based variation
    float pos_factor = sin(vertex_position.x * 5.0 + vertex_position.y * 3.0 +
                          vertex_position.z * 4.0 + TIME * warp_speed);
    color.rgb += pos_factor * 0.1;

    // Apply material properties
    ALBEDO = color.rgb;
    METALLIC = 0.3 + distortion_factor * 0.4;
    ROUGHNESS = 0.2 - distortion_factor * 0.15;
    EMISSION = color.rgb * emission_strength * distortion_factor;
}