#[compute]
#version 450

#include "res://addons/godot_nodes/shaders/noise_common.gdshaderinc"

layout(local_size_x = 8, local_size_y = 8, local_size_z = 1) in;

layout(set = 0, binding = 0, std430) restrict writeonly buffer OutputBuffer {
    float data[];
}
output_buffer;

// bounds: min_x, max_x, min_y, max_y
// noise_params0: frequency, lacunarity, persistence, z
// noise_params1: exponent, offset, gain, displacement
// dims: width, height, octaves, seed
// misc: quality, generator_type, enable_distance, <unused>
layout(push_constant, std430) uniform Params {
    vec4 bounds;
    vec4 noise_params0;
    vec4 noise_params1;
    ivec4 dims;
    ivec4 misc;
}
params;

const int GENERATOR_PERLIN = 0;
const int GENERATOR_BILLOW = 1;
const int GENERATOR_RIDGED_MULTI = 2;
const int GENERATOR_VORONOI = 3;
const int GENERATOR_SPHERES = 4;
const int GENERATOR_CYLINDERS = 5;
const int GENERATOR_CHECKERBOARD = 6;
const int GENERATOR_SIMPLEX = 7;

void main() {
    ivec2 pixel = ivec2(gl_GlobalInvocationID.xy);
    int width = params.dims.x;
    int height = params.dims.y;

    if (pixel.x >= width || pixel.y >= height) {
        return;
    }

    float u = float(pixel.x) / float(max(width - 1, 1));
    float v = float(pixel.y) / float(max(height - 1, 1));

    float x = mix(params.bounds.x, params.bounds.y, u);
    float y = mix(params.bounds.z, params.bounds.w, v);
    float z = params.noise_params0.w;
    vec3 pos = vec3(x, y, z);

    float frequency = params.noise_params0.x;
    float lacunarity = params.noise_params0.y;
    float persistence = params.noise_params0.z;

    float exponent = params.noise_params1.x;
    float offset = params.noise_params1.y;
    float gain = params.noise_params1.z;
    float displacement = params.noise_params1.w;

    int octaves = params.dims.z;
    int seed = params.dims.w;

    int quality = params.misc.x;
    int generator_type = params.misc.y;
    bool enable_distance = params.misc.z != 0;

    float value = 0.0;

    if (generator_type == GENERATOR_PERLIN) {
        value = noise_perlin_fbm(pos, octaves, frequency, lacunarity, persistence, seed, quality);
    } else if (generator_type == GENERATOR_BILLOW) {
        value = noise_billow_fbm(pos, octaves, frequency, lacunarity, persistence, seed, quality);
    } else if (generator_type == GENERATOR_RIDGED_MULTI) {
        value = noise_ridged_multi_fbm(pos, octaves, frequency, lacunarity, seed, exponent, offset, gain, quality);
    } else if (generator_type == GENERATOR_VORONOI) {
        value = noise_voronoi(pos, frequency, displacement, enable_distance, seed);
    } else if (generator_type == GENERATOR_SPHERES) {
        value = noise_spheres(pos, frequency);
    } else if (generator_type == GENERATOR_CYLINDERS) {
        value = noise_cylinders(pos, frequency);
    } else if (generator_type == GENERATOR_CHECKERBOARD) {
        value = noise_checkerboard(pos);
    } else if (generator_type == GENERATOR_SIMPLEX) {
        value = noise_simplex_fbm(pos, octaves, frequency, lacunarity, persistence, seed);
    }

    int idx = pixel.y * width + pixel.x;
    output_buffer.data[idx] = value;
}
