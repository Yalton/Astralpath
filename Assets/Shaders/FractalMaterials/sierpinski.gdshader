shader_type spatial;

// Ray marching parameters
uniform int max_steps = 100;
uniform float max_distance = 100.0;
uniform float surface_distance = 0.01;

// Pattern controls
uniform int iterations = 5;
uniform float scale_factor = 0.5;
uniform float rotation_speed = 0.5;
uniform vec4 base_color : source_color = vec4(0.2, 0.4, 0.8, 1.0);
uniform vec4 glow_color : source_color = vec4(0.4, 0.6, 1.0, 1.0);

varying vec3 world_vertex;
varying vec3 world_normal;

// SDF for a basic hexagonal prism
float sdHexPrism(vec3 p, vec2 h) {
    vec3 q = abs(p);
    return max(q.z - h.y,
              max(q.x * 0.866025 + q.y * 0.5, q.y) - h.x);
}

// Rotation matrix around Y axis
mat3 rotateY(float angle) {
    float s = sin(angle);
    float c = cos(angle);
    return mat3(
        vec3(c, 0, -s),
        vec3(0, 1, 0),
        vec3(s, 0, c)
    );
}

// Main SDF combining all iterations
float map(vec3 p) {
    float d = max_distance;
    float scale = 1.0;
    float time = TIME * rotation_speed;

    for(int i = 0; i < iterations; i++) {
        // Rotate and position the point
        vec3 q = p * rotateY(time + float(i) * 1.2);
        q.xz *= scale;

        // Basic hex prism
        float prism = sdHexPrism(q, vec2(1.0, 0.2) * scale);

        // Combine with previous iterations
        d = min(d, prism);

        // Scale down and offset for next iteration
        scale *= scale_factor;
        p.y += 1.0 * scale;
    }

    return d;
}

// Calculate normal using gradient
vec3 calculate_normal(vec3 p) {
    const vec2 k = vec2(1.0, -1.0);
    const float h = 0.0001;
    return normalize(
        k.xyy * map(p + k.xyy * h) +
        k.yyx * map(p + k.yyx * h) +
        k.yxy * map(p + k.yxy * h) +
        k.xxx * map(p + k.xxx * h)
    );
}

// Ray marching function
float ray_march(vec3 ray_origin, vec3 ray_dir) {
    float distance_origin = 0.0;

    for(int i = 0; i < max_steps; i++) {
        vec3 p = ray_origin + ray_dir * distance_origin;
        float distance_scene = map(p);

        distance_origin += distance_scene;

        if(distance_scene < surface_distance || distance_origin > max_distance) {
            break;
        }
    }

    return distance_origin;
}

void vertex() {
    world_vertex = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
    world_normal = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
}

void fragment() {
    // Calculate ray origin and direction
    vec3 ray_origin = CAMERA_POSITION_WORLD;
    vec3 ray_dir = normalize(world_vertex - ray_origin);

    // Perform ray marching
    float d = ray_march(ray_origin, ray_dir);

    // If we hit something
    if(d < max_distance) {
        // Calculate hit position and normal
        vec3 p = ray_origin + ray_dir * d;
        vec3 normal = calculate_normal(p);

        // Calculate color based on height and normal
        float height_factor = fract(p.y * 0.5);
        vec3 color = mix(base_color.rgb, glow_color.rgb, height_factor);

        // Apply basic lighting
        float fresnel = pow(1.0 - max(dot(normal, -ray_dir), 0.0), 3.0);
        color += glow_color.rgb * fresnel;

        // Set material properties
        ALBEDO = color;
        METALLIC = 0.8;
        ROUGHNESS = 0.2;
        EMISSION = color * fresnel * 0.5;
    } else {
        // Discard fragments that didn't hit anything
        discard;
    }
}