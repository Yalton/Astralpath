shader_type spatial;

// Animation and flow controls
uniform float time_scale : hint_range(0.1, 2.0) = 0.5;
uniform float flow_strength : hint_range(0.0, 2.0) = 0.5;
uniform float wave_scale : hint_range(0.1, 5.0) = 1.0;
uniform float aberration_strength : hint_range(0.0, 0.1) = 0.02;

// Color controls
uniform vec4 base_color : source_color = vec4(0.2, 0.4, 0.8, 1.0);
uniform vec4 flow_color : source_color = vec4(0.4, 0.2, 0.8, 1.0);
uniform float emission_strength : hint_range(0.0, 5.0) = 1.0;
uniform float transparency : hint_range(0.0, 1.0) = 0.2;

varying vec3 vertex_position;
varying float flow_value;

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

float flow_field(vec3 p) {
    float time = TIME * time_scale;

    // Create flowing motion
    float flow = sin(p.x * wave_scale + time) * cos(p.z * wave_scale + time * 0.7) *
                 sin(p.y * wave_scale + time * 0.5);

    // Add different frequency waves
    flow += 0.5 * sin(p.x * wave_scale * 2.0 + time * 1.3) *
                  cos(p.z * wave_scale * 2.0 + time * 0.9) *
                  sin(p.y * wave_scale * 2.0 + time * 1.1);

    // Add noise detail
    flow += 0.25 * noise(p * wave_scale * 3.0 + time * 0.5);

    return flow;
}

void vertex() {
    // Calculate flow displacement
    vec3 pos = VERTEX;
    float flow = flow_field(pos);

    // Displace vertex along normal
    VERTEX += NORMAL * flow * flow_strength;
    vertex_position = VERTEX;
    flow_value = flow;

    // Add subtle rotation to normals for flowing effect
    float time = TIME * time_scale;
    vec3 modified_normal = normalize(NORMAL + vec3(
        sin(time + pos.x) * 0.1,
        cos(time + pos.y) * 0.1,
        sin(time + pos.z) * 0.1
    ));
    NORMAL = modified_normal;
}

void fragment() {
    // Calculate chromatic aberration
    vec2 uv = SCREEN_UV;
    float aberration = aberration_strength * (1.0 + sin(TIME * 0.5)) * 0.5;

    // Blend colors based on flow
    vec4 color = mix(base_color, flow_color, flow_value * 0.5 + 0.5);

    // Add color shifting over time
    float time = TIME * time_scale;
    color.rgb += vec3(
        sin(time * 0.4) * 0.1,
        cos(time * 0.5) * 0.1,
        sin(time * 0.6) * 0.1
    );

    // Apply material properties
    ALBEDO = color.rgb;
    METALLIC = 0.1;
    ROUGHNESS = 0.3 + flow_value * 0.2;
    EMISSION = color.rgb * emission_strength * (0.5 + flow_value * 0.5);
    ALPHA = 1.0 - transparency;
}