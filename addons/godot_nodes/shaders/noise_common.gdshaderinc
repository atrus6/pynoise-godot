// Shared libnoise-style gradient noise, ported from pynoise
// (pynoise/noise.py + pynoise/kernels.cl, gradient vector table and
// coherent-noise math).
//
// This is a Godot ShaderInclude resource: pull it into any shader
// (compute .glsl or VisualShaderNodeCustom global code) with
//   #include "res://addons/godot_nodes/shaders/noise_common.gdshaderinc"
//
// Quality levels match pynoise.quality.Quality: 1=fast, 2=std, 3=best.
//
// Simplex noise fidelity caveat: pynoise.noisemodule.Simplex derives its
// permutation table from numpy's RandomState(seed).permutation(256),
// which is Mersenne-Twister-based and impractical to reproduce bit-exact
// in a shader. noise_simplex_octave below uses a fixed permutation table
// (SIMPLEX_PERM) with `seed` folded in via XOR instead -- correct simplex
// noise, seed-varying, but not numerically identical to pynoise's output
// for a given seed (unlike Perlin/Billow/RidgedMulti/Voronoi/Spheres/
// Cylinders/Checkerboard, which are exact ports).

const int X_NOISE_GEN = 1619;
const int Y_NOISE_GEN = 31337;
const int Z_NOISE_GEN = 6971;
const int SEED_NOISE_GEN = 1013;

const vec4 VECTOR_TABLE[256] = vec4[256](
    vec4(-0.763874, -0.596439, -0.246489, 0.0), vec4(0.396055, 0.904518, -0.158073, 0.0), vec4(-0.499004, -0.8665, -0.0131631, 0.0), vec4(0.468724, -0.824756, 0.316346, 0.0),
    vec4(0.829598, 0.43195, 0.353816, 0.0), vec4(-0.454473, 0.629497, -0.630228, 0.0), vec4(-0.162349, -0.869962, -0.465628, 0.0), vec4(0.932805, 0.253451, 0.256198, 0.0),
    vec4(-0.345419, 0.927299, -0.144227, 0.0), vec4(-0.715026, -0.293698, -0.634413, 0.0), vec4(-0.245997, 0.717467, -0.651711, 0.0), vec4(-0.967409, -0.250435, -0.037451, 0.0),
    vec4(0.901729, 0.397108, -0.170852, 0.0), vec4(0.892657, -0.0720622, -0.444938, 0.0), vec4(0.0260084, -0.0361701, 0.999007, 0.0), vec4(0.949107, -0.19486, 0.247439, 0.0),
    vec4(0.471803, -0.807064, -0.355036, 0.0), vec4(0.879737, 0.141845, 0.453809, 0.0), vec4(0.570747, 0.696415, 0.435033, 0.0), vec4(-0.141751, -0.988233, -0.0574584, 0.0),
    vec4(-0.58219, -0.0303005, 0.812488, 0.0), vec4(-0.60922, 0.239482, -0.755975, 0.0), vec4(0.299394, -0.197066, -0.933557, 0.0), vec4(-0.851615, -0.220702, -0.47544, 0.0),
    vec4(0.848886, 0.341829, -0.403169, 0.0), vec4(-0.156129, -0.687241, 0.709453, 0.0), vec4(-0.665651, 0.626724, 0.405124, 0.0), vec4(0.595914, -0.674582, 0.43569, 0.0),
    vec4(0.171025, -0.509292, 0.843428, 0.0), vec4(0.78605, 0.536414, -0.307222, 0.0), vec4(0.18905, -0.791613, 0.581042, 0.0), vec4(-0.294916, 0.844994, 0.446105, 0.0),
    vec4(0.342031, -0.58736, -0.7335, 0.0), vec4(0.57155, 0.7869, 0.232635, 0.0), vec4(0.885026, -0.408223, 0.223791, 0.0), vec4(-0.789518, 0.571645, 0.223347, 0.0),
    vec4(0.774571, 0.31566, 0.548087, 0.0), vec4(-0.79695, -0.0433603, -0.602487, 0.0), vec4(-0.142425, -0.473249, -0.869339, 0.0), vec4(-0.0698838, 0.170442, 0.982886, 0.0),
    vec4(0.687815, -0.484748, 0.540306, 0.0), vec4(0.543703, -0.534446, -0.647112, 0.0), vec4(0.97186, 0.184391, -0.146588, 0.0), vec4(0.707084, 0.485713, -0.513921, 0.0),
    vec4(0.942302, 0.331945, 0.043348, 0.0), vec4(0.499084, 0.599922, 0.625307, 0.0), vec4(-0.289203, 0.211107, 0.9337, 0.0), vec4(0.412433, -0.71667, -0.56239, 0.0),
    vec4(0.87721, -0.082816, 0.47291, 0.0), vec4(-0.420685, -0.214278, 0.881538, 0.0), vec4(0.752558, -0.0391579, 0.657361, 0.0), vec4(0.0765725, -0.996789, 0.0234082, 0.0),
    vec4(-0.544312, -0.309435, -0.779727, 0.0), vec4(-0.455358, -0.415572, 0.787368, 0.0), vec4(-0.874586, 0.483746, 0.0330131, 0.0), vec4(0.245172, -0.0838623, 0.965846, 0.0),
    vec4(0.382293, -0.432813, 0.81641, 0.0), vec4(-0.287735, -0.905514, 0.311853, 0.0), vec4(-0.667704, 0.704955, -0.239186, 0.0), vec4(0.717885, -0.464002, -0.518983, 0.0),
    vec4(0.976342, -0.214895, 0.0240053, 0.0), vec4(-0.0733096, -0.921136, 0.382276, 0.0), vec4(-0.986284, 0.151224, -0.0661379, 0.0), vec4(-0.899319, -0.429671, 0.0812908, 0.0),
    vec4(0.652102, -0.724625, 0.222893, 0.0), vec4(0.203761, 0.458023, -0.865272, 0.0), vec4(-0.030396, 0.698724, -0.714745, 0.0), vec4(-0.460232, 0.839138, 0.289887, 0.0),
    vec4(-0.0898602, 0.837894, 0.538386, 0.0), vec4(-0.731595, 0.0793784, 0.677102, 0.0), vec4(-0.447236, -0.788397, 0.422386, 0.0), vec4(0.186481, 0.645855, -0.740335, 0.0),
    vec4(-0.259006, 0.935463, 0.240467, 0.0), vec4(0.445839, 0.819655, -0.359712, 0.0), vec4(0.349962, 0.755022, -0.554499, 0.0), vec4(-0.997078, -0.0359577, 0.0673977, 0.0),
    vec4(-0.431163, -0.147516, -0.890133, 0.0), vec4(0.299648, -0.63914, 0.708316, 0.0), vec4(0.397043, 0.566526, -0.722084, 0.0), vec4(-0.502489, 0.438308, -0.745246, 0.0),
    vec4(0.0687235, 0.354097, 0.93268, 0.0), vec4(-0.0476651, -0.462597, 0.885286, 0.0), vec4(-0.221934, 0.900739, -0.373383, 0.0), vec4(-0.956107, -0.225676, 0.186893, 0.0),
    vec4(-0.187627, 0.391487, -0.900852, 0.0), vec4(-0.224209, -0.315405, 0.92209, 0.0), vec4(-0.730807, -0.537068, 0.421283, 0.0), vec4(-0.0353135, -0.816748, 0.575913, 0.0),
    vec4(-0.941391, 0.176991, -0.287153, 0.0), vec4(-0.154174, 0.390458, 0.90762, 0.0), vec4(-0.283847, 0.533842, 0.796519, 0.0), vec4(-0.482737, -0.850448, 0.209052, 0.0),
    vec4(-0.649175, 0.477748, 0.591886, 0.0), vec4(0.885373, -0.405387, -0.227543, 0.0), vec4(-0.147261, 0.181623, -0.972279, 0.0), vec4(0.0959236, -0.115847, -0.988624, 0.0),
    vec4(-0.89724, -0.191348, 0.397928, 0.0), vec4(0.903553, -0.428461, -0.00350461, 0.0), vec4(0.849072, -0.295807, -0.437693, 0.0), vec4(0.65551, 0.741754, -0.141804, 0.0),
    vec4(0.61598, -0.178669, 0.767232, 0.0), vec4(0.0112967, 0.932256, -0.361623, 0.0), vec4(-0.793031, 0.258012, 0.551845, 0.0), vec4(0.421933, 0.454311, 0.784585, 0.0),
    vec4(-0.319993, 0.0401618, -0.946568, 0.0), vec4(-0.81571, 0.551307, -0.175151, 0.0), vec4(-0.377644, 0.00322313, 0.925945, 0.0), vec4(0.129759, -0.666581, -0.734052, 0.0),
    vec4(0.601901, -0.654237, -0.457919, 0.0), vec4(-0.927463, -0.0343576, -0.372334, 0.0), vec4(-0.438663, -0.868301, -0.231578, 0.0), vec4(-0.648845, -0.749138, -0.133387, 0.0),
    vec4(0.507393, -0.588294, 0.629653, 0.0), vec4(0.726958, 0.623665, 0.287358, 0.0), vec4(0.411159, 0.367614, -0.834151, 0.0), vec4(0.806333, 0.585117, -0.0864016, 0.0),
    vec4(0.263935, -0.880876, 0.392932, 0.0), vec4(0.421546, -0.201336, 0.884174, 0.0), vec4(-0.683198, -0.569557, -0.456996, 0.0), vec4(-0.117116, -0.0406654, -0.992285, 0.0),
    vec4(-0.643679, -0.109196, -0.757465, 0.0), vec4(-0.561559, -0.62989, 0.536554, 0.0), vec4(0.0628422, 0.104677, -0.992519, 0.0), vec4(0.480759, -0.2867, -0.828658, 0.0),
    vec4(-0.228559, -0.228965, -0.946222, 0.0), vec4(-0.10194, -0.65706, -0.746914, 0.0), vec4(0.0689193, -0.678236, 0.731605, 0.0), vec4(0.401019, -0.754026, 0.52022, 0.0),
    vec4(-0.742141, 0.547083, -0.387203, 0.0), vec4(-0.00210603, -0.796417, -0.604745, 0.0), vec4(0.296725, -0.409909, -0.862513, 0.0), vec4(-0.260932, -0.798201, 0.542945, 0.0),
    vec4(-0.641628, 0.742379, 0.192838, 0.0), vec4(-0.186009, -0.101514, 0.97729, 0.0), vec4(0.106711, -0.962067, 0.251079, 0.0), vec4(-0.743499, 0.30988, -0.592607, 0.0),
    vec4(-0.795853, -0.605066, -0.0226607, 0.0), vec4(-0.828661, -0.419471, -0.370628, 0.0), vec4(0.0847218, -0.489815, -0.8677, 0.0), vec4(-0.381405, 0.788019, -0.483276, 0.0),
    vec4(0.282042, -0.953394, 0.107205, 0.0), vec4(0.530774, 0.847413, 0.0130696, 0.0), vec4(0.0515397, 0.922524, 0.382484, 0.0), vec4(-0.631467, -0.709046, 0.313852, 0.0),
    vec4(0.688248, 0.517273, 0.508668, 0.0), vec4(0.646689, -0.333782, -0.685845, 0.0), vec4(-0.932528, -0.247532, -0.262906, 0.0), vec4(0.630609, 0.68757, -0.359973, 0.0),
    vec4(0.577805, -0.394189, 0.714673, 0.0), vec4(-0.887833, -0.437301, -0.14325, 0.0), vec4(0.690982, 0.174003, 0.701617, 0.0), vec4(-0.866701, 0.0118182, 0.498689, 0.0),
    vec4(-0.482876, 0.727143, 0.487949, 0.0), vec4(-0.577567, 0.682593, -0.447752, 0.0), vec4(0.373768, 0.0982991, 0.922299, 0.0), vec4(0.170744, 0.964243, -0.202687, 0.0),
    vec4(0.993654, -0.035791, -0.106632, 0.0), vec4(0.587065, 0.4143, -0.695493, 0.0), vec4(-0.396509, 0.26509, -0.878924, 0.0), vec4(-0.0866853, 0.83553, -0.542563, 0.0),
    vec4(0.923193, 0.133398, -0.360443, 0.0), vec4(0.00379108, -0.258618, 0.965972, 0.0), vec4(0.239144, 0.245154, -0.939526, 0.0), vec4(0.758731, -0.555871, 0.33961, 0.0),
    vec4(0.295355, 0.309513, 0.903862, 0.0), vec4(0.0531222, -0.91003, -0.411124, 0.0), vec4(0.270452, 0.0229439, -0.96246, 0.0), vec4(0.563634, 0.0324352, 0.825387, 0.0),
    vec4(0.156326, 0.147392, 0.976646, 0.0), vec4(-0.0410141, 0.981824, 0.185309, 0.0), vec4(-0.385562, -0.576343, -0.720535, 0.0), vec4(0.388281, 0.904441, 0.176702, 0.0),
    vec4(0.945561, -0.192859, -0.262146, 0.0), vec4(0.844504, 0.520193, 0.127325, 0.0), vec4(0.0330893, 0.999121, -0.0257505, 0.0), vec4(-0.592616, -0.482475, -0.644999, 0.0),
    vec4(0.539471, 0.631024, -0.557476, 0.0), vec4(0.655851, -0.027319, -0.754396, 0.0), vec4(0.274465, 0.887659, 0.369772, 0.0), vec4(-0.123419, 0.975177, -0.183842, 0.0),
    vec4(-0.223429, 0.708045, 0.66989, 0.0), vec4(-0.908654, 0.196302, 0.368528, 0.0), vec4(-0.95759, -0.00863708, 0.288005, 0.0), vec4(0.960535, 0.030592, 0.276472, 0.0),
    vec4(-0.413146, 0.907537, 0.0754161, 0.0), vec4(-0.847992, 0.350849, -0.397259, 0.0), vec4(0.614736, 0.395841, 0.68221, 0.0), vec4(-0.503504, -0.666128, -0.550234, 0.0),
    vec4(-0.268833, -0.738524, -0.618314, 0.0), vec4(0.792737, -0.60001, -0.107502, 0.0), vec4(-0.637582, 0.508144, -0.579032, 0.0), vec4(0.750105, 0.282165, -0.598101, 0.0),
    vec4(-0.351199, -0.392294, -0.850155, 0.0), vec4(0.250126, -0.960993, -0.118025, 0.0), vec4(-0.732341, 0.680909, -0.0063274, 0.0), vec4(-0.760674, -0.141009, 0.633634, 0.0),
    vec4(0.222823, -0.304012, 0.926243, 0.0), vec4(0.209178, 0.505671, 0.836984, 0.0), vec4(0.757914, -0.56629, -0.323857, 0.0), vec4(-0.782926, -0.339196, 0.52151, 0.0),
    vec4(-0.462952, 0.585565, 0.665424, 0.0), vec4(0.61879, 0.194119, -0.761194, 0.0), vec4(0.741388, -0.276743, 0.611357, 0.0), vec4(0.707571, 0.702621, 0.0752872, 0.0),
    vec4(0.156562, 0.819977, 0.550569, 0.0), vec4(-0.793606, 0.440216, 0.42, 0.0), vec4(0.234547, 0.885309, -0.401517, 0.0), vec4(0.132598, 0.80115, -0.58359, 0.0),
    vec4(-0.377899, -0.639179, 0.669808, 0.0), vec4(-0.865993, -0.396465, 0.304748, 0.0), vec4(-0.624815, -0.44283, 0.643046, 0.0), vec4(-0.485705, 0.825614, -0.287146, 0.0),
    vec4(-0.971788, 0.175535, 0.157529, 0.0), vec4(-0.456027, 0.392629, 0.798675, 0.0), vec4(-0.0104443, 0.521623, -0.853112, 0.0), vec4(-0.660575, -0.74519, 0.091282, 0.0),
    vec4(-0.0157698, -0.307475, -0.951425, 0.0), vec4(-0.603467, -0.250192, 0.757121, 0.0), vec4(0.506876, 0.25006, 0.824952, 0.0), vec4(0.255404, 0.966794, 0.00884498, 0.0),
    vec4(0.466764, -0.874228, -0.133625, 0.0), vec4(0.475077, -0.0682351, -0.877295, 0.0), vec4(-0.224967, -0.938972, -0.260233, 0.0), vec4(-0.377929, -0.814757, -0.439705, 0.0),
    vec4(-0.305847, 0.542333, -0.782517, 0.0), vec4(0.26658, -0.902905, -0.337191, 0.0), vec4(0.0275773, 0.322158, -0.946284, 0.0), vec4(0.0185422, 0.716349, 0.697496, 0.0),
    vec4(-0.20483, 0.978416, 0.0273371, 0.0), vec4(-0.898276, 0.373969, 0.230752, 0.0), vec4(-0.00909378, 0.546594, 0.837349, 0.0), vec4(0.6602, -0.751089, 0.000959236, 0.0),
    vec4(0.855301, -0.303056, 0.420259, 0.0), vec4(0.797138, 0.0623013, -0.600574, 0.0), vec4(0.48947, -0.866813, 0.0951509, 0.0), vec4(0.251142, 0.674531, 0.694216, 0.0),
    vec4(-0.578422, -0.737373, -0.348867, 0.0), vec4(-0.254689, -0.514807, 0.818601, 0.0), vec4(0.374972, 0.761612, 0.528529, 0.0), vec4(0.640303, -0.734271, -0.225517, 0.0),
    vec4(-0.638076, 0.285527, 0.715075, 0.0), vec4(0.772956, -0.15984, -0.613995, 0.0), vec4(0.798217, -0.590628, 0.118356, 0.0), vec4(-0.986276, -0.0578337, -0.154644, 0.0),
    vec4(-0.312988, -0.94549, 0.0899272, 0.0), vec4(-0.497338, 0.178325, 0.849032, 0.0), vec4(-0.101136, -0.981014, 0.165477, 0.0), vec4(-0.521688, 0.0553434, -0.851339, 0.0),
    vec4(-0.786182, -0.583814, 0.202678, 0.0), vec4(-0.565191, 0.821858, -0.0714658, 0.0), vec4(0.437895, 0.152598, -0.885981, 0.0), vec4(-0.92394, 0.353436, -0.14635, 0.0),
    vec4(0.212189, -0.815162, -0.538969, 0.0), vec4(-0.859262, 0.143405, -0.491024, 0.0), vec4(0.991353, 0.112814, 0.0670273, 0.0), vec4(0.0337884, -0.979891, -0.196654, 0.0)
);

float noise_scurve3(float a) {
    return a * a * (3.0 - 2.0 * a);
}

float noise_scurve5(float a) {
    return (6.0 * pow(a, 5.0)) - (15.0 * pow(a, 4.0)) + (10.0 * pow(a, 3.0));
}

// pynoise.noisemodule floors toward zero-then-minus-one instead of a
// true floor, matching libnoise's lattice-corner convention (biases
// exact-integer coordinates onto the x1/y1/z1 corner, not x0/y0/z0).
int noise_lattice_floor(float v) {
    return (v > 0.0) ? int(v) : int(v) - 1;
}

float noise_gradient_3d(vec3 f, ivec3 i, int seed) {
    int vector_index = (X_NOISE_GEN * i.x) + (Y_NOISE_GEN * i.y) + (Z_NOISE_GEN * i.z) + (SEED_NOISE_GEN * seed);
    uint idx = uint(vector_index);
    idx = idx ^ (idx >> 8u);
    idx = idx & 0xffu;

    vec3 v = VECTOR_TABLE[idx].xyz;
    vec3 vp = f - vec3(i);

    return (v.x * vp.x) + (v.y * vp.y) + (v.z * vp.z) * 2.12;
}

// quality: 1 = fast (linear), 2 = std (scurve3), 3 = best (scurve5).
float noise_gradient_coherent_3d(vec3 p, int seed, int quality) {
    ivec3 i0 = ivec3(noise_lattice_floor(p.x), noise_lattice_floor(p.y), noise_lattice_floor(p.z));
    ivec3 i1 = i0 + ivec3(1);

    vec3 s = p - vec3(i0);
    if (quality == 1) {
        // s already linear
    } else if (quality == 2) {
        s = vec3(noise_scurve3(s.x), noise_scurve3(s.y), noise_scurve3(s.z));
    } else {
        s = vec3(noise_scurve5(s.x), noise_scurve5(s.y), noise_scurve5(s.z));
    }

    float n0 = noise_gradient_3d(p, ivec3(i0.x, i0.y, i0.z), seed);
    float n1 = noise_gradient_3d(p, ivec3(i1.x, i0.y, i0.z), seed);
    float ix0 = mix(n0, n1, s.x);

    n0 = noise_gradient_3d(p, ivec3(i0.x, i1.y, i0.z), seed);
    n1 = noise_gradient_3d(p, ivec3(i1.x, i1.y, i0.z), seed);
    float ix1 = mix(n0, n1, s.x);
    float iy0 = mix(ix0, ix1, s.y);

    n0 = noise_gradient_3d(p, ivec3(i0.x, i0.y, i1.z), seed);
    n1 = noise_gradient_3d(p, ivec3(i1.x, i0.y, i1.z), seed);
    ix0 = mix(n0, n1, s.x);

    n0 = noise_gradient_3d(p, ivec3(i0.x, i1.y, i1.z), seed);
    n1 = noise_gradient_3d(p, ivec3(i1.x, i1.y, i1.z), seed);
    ix1 = mix(n0, n1, s.x);
    float iy1 = mix(ix0, ix1, s.y);

    return mix(iy0, iy1, s.z);
}

// Perlin fBm, ported from pynoise.noisemodule.Perlin.get_value.
// octaves is capped at 30 (same cap pynoise's RidgedMulti uses) so the
// loop bound is a compile-time constant; pass a smaller runtime value
// via `octaves` to use fewer.
float noise_perlin_fbm(vec3 p, int octaves, float frequency, float lacunarity, float persistence, int seed, int quality) {
    float value = 0.0;
    float cur_persistence = 1.0;

    p *= frequency;

    for (int i = 0; i < 30; i++) {
        if (i >= octaves) {
            break;
        }

        int octave_seed = int(uint(seed + i) & 0xffffffffu);
        float signal = noise_gradient_coherent_3d(p, octave_seed, quality);
        value += signal * cur_persistence;

        p *= lacunarity;
        cur_persistence *= persistence;
    }

    return value;
}

// Billow fBm, ported from pynoise.noisemodule.Billow.get_value: same
// octave loop as Perlin, but each octave's signal is folded through
// abs() and rescaled, then the whole sum is shifted by 0.5.
float noise_billow_fbm(vec3 p, int octaves, float frequency, float lacunarity, float persistence, int seed, int quality) {
    float value = 0.0;
    float cur_persistence = 1.0;

    p *= frequency;

    for (int i = 0; i < 30; i++) {
        if (i >= octaves) {
            break;
        }

        int octave_seed = int(uint(seed + i) & 0xffffffffu);
        float signal = noise_gradient_coherent_3d(p, octave_seed, quality);
        signal = 2.0 * abs(signal) - 1.0;
        value += signal * cur_persistence;

        p *= lacunarity;
        cur_persistence *= persistence;
    }

    value += 0.5;

    return value;
}

// Ridged multifractal, ported from pynoise.noisemodule.RidgedMulti.
// get_value. pynoise precomputes weights[i] = lacunarity^(-exponent*i)
// once per instance; here it's recomputed per-octave with pow(), which
// is equivalent since frequency starts at 1 and scales by lacunarity
// each octave.
float noise_ridged_multi_fbm(vec3 p, int octaves, float frequency, float lacunarity, int seed, float exponent, float offset, float gain, int quality) {
    p *= frequency;

    float value = 0.0;
    float weight = 1.0;

    for (int i = 0; i < 30; i++) {
        if (i >= octaves) {
            break;
        }

        int octave_seed = int(uint(seed + i) & 0x7fffffffu);
        float signal = noise_gradient_coherent_3d(p, octave_seed, quality);
        signal = abs(signal);
        signal = offset - signal;
        signal *= signal;
        signal *= weight;

        weight = clamp(signal * gain, 0.0, 1.0);

        float octave_weight = pow(lacunarity, -exponent * float(i));
        value += signal * octave_weight;

        p *= lacunarity;
    }

    return (value * 1.25) - 1.0;
}

// Concentric spheres around the origin, ported from kernels.cl's
// `spheres` kernel (pynoise.noisemodule.Spheres).
float noise_spheres(vec3 p, float frequency) {
    float center = length(p * frequency);
    float small_v = center - floor(center);
    float large_v = 1.0 - small_v;
    float nearest = min(small_v, large_v);

    return 1.0 - (nearest * 4.0);
}

// Concentric cylinders around the y axis, ported from kernels.cl's
// `cylinders` kernel (pynoise.noisemodule.Cylinders).
float noise_cylinders(vec3 p, float frequency) {
    float center = length(vec2(p.x, p.z) * frequency);
    float small_v = center - floor(center);
    float large_v = 1.0 - small_v;
    float nearest = min(small_v, large_v);

    return 1.0 - (nearest * 4.0);
}

// Ported from pynoise.noisemodule.Checkerboard._checker. Note: like the
// original, this does NOT scale by frequency (pynoise's Checkerboard
// only applies frequency through the batched get_values() array-scaling
// path, never in get_value() itself -- this matches get_value()).
float noise_checkerboard(vec3 p) {
    int ix = int(floor(p.x));
    int iy = int(floor(p.y));
    int iz = int(floor(p.z));

    int parity = (ix & 1) ^ (iy & 1) ^ (iz & 1);

    return parity != 0 ? -1.0 : 1.0;
}

// pynoise.noise.int_value_noise_3d / value_noise_3d. Computed with
// 32-bit unsigned wraparound throughout (matching Python's implicit
// arbitrary-precision-then-mask-to-31-bits, which is equivalent to
// wrapping mod 2^32 and then masking the low 31 bits).
int noise_int_value_3d(int ix, int iy, int iz, int seed) {
    int sum = (X_NOISE_GEN * ix) + (Y_NOISE_GEN * iy) + (Z_NOISE_GEN * iz) + (SEED_NOISE_GEN * seed);
    uint n = uint(sum) & 0x7fffffffu;
    n = (n >> 13u) ^ n;

    uint result = (n * ((n * n * 60493u) + 19990303u)) + 1376312589u;

    return int(result & 0x7fffffffu);
}

float noise_value_3d(int ix, int iy, int iz, int seed) {
    return 1.0 - (float(noise_int_value_3d(ix, iy, iz, seed)) / 1073741824.0);
}

// Voronoi cells, ported from pynoise.noisemodule.Voronoi.get_value.
// The 4x4x4 neighbor search matches Python's range(n-2, n+2) (4 values:
// n-2, n-1, n, n+1), not a 5-wide range.
float noise_voronoi(vec3 p, float frequency, float displacement, bool enable_distance, int seed) {
    p *= frequency;

    int x_int = noise_lattice_floor(p.x);
    int y_int = noise_lattice_floor(p.y);
    int z_int = noise_lattice_floor(p.z);

    float min_dist = 2147483647.0;
    vec3 candidate = vec3(0.0);

    for (int dz = -2; dz < 2; dz++) {
        for (int dy = -2; dy < 2; dy++) {
            for (int dx = -2; dx < 2; dx++) {
                int xcur = x_int + dx;
                int ycur = y_int + dy;
                int zcur = z_int + dz;

                float xpos = float(xcur) + noise_value_3d(xcur, ycur, zcur, seed);
                float ypos = float(ycur) + noise_value_3d(xcur, ycur, zcur, seed + 1);
                float zpos = float(zcur) + noise_value_3d(xcur, ycur, zcur, seed + 2);

                vec3 pos = vec3(xpos, ypos, zpos);
                vec3 d = pos - p;
                float dist = dot(d, d);

                if (dist < min_dist) {
                    min_dist = dist;
                    candidate = pos;
                }
            }
        }
    }

    float value = 0.0;
    if (enable_distance) {
        vec3 d = candidate - p;
        value = sqrt(dot(d, d)) * sqrt(3.0) - 1.0;
    }

    ivec3 candidate_floor = ivec3(floor(candidate));
    return value + (displacement * noise_value_3d(candidate_floor.x, candidate_floor.y, candidate_floor.z, 0));
}

// Fixed permutation table for simplex noise (see fidelity caveat at the
// top of this file). Generated once offline as a shuffle of 0..255,
// tiled to 512 entries so `perm[a + perm[b]]`-style lookups never
// need an extra modulo.
const int SIMPLEX_PERM[512] = int[512](
    195, 240, 15, 244, 60, 109, 102, 223, 253, 242, 147, 66, 30, 83, 210, 48,
    125, 201, 206, 167, 186, 188, 197, 143, 131, 27, 215, 251, 104, 43, 158, 162,
    41, 132, 226, 50, 101, 152, 173, 187, 107, 112, 56, 20, 254, 114, 111, 136,
    192, 59, 88, 54, 97, 151, 194, 128, 28, 129, 165, 79, 44, 53, 227, 179,
    239, 196, 110, 176, 184, 189, 245, 82, 174, 207, 148, 169, 185, 33, 23, 105,
    75, 171, 166, 191, 228, 118, 1, 178, 130, 10, 135, 57, 205, 80, 150, 123,
    222, 64, 160, 95, 229, 93, 85, 236, 250, 168, 164, 52, 161, 137, 202, 255,
    0, 199, 241, 157, 67, 220, 231, 96, 84, 142, 180, 65, 108, 8, 198, 156,
    74, 170, 31, 61, 58, 230, 144, 14, 121, 32, 94, 190, 120, 63, 100, 211,
    98, 55, 81, 127, 248, 209, 46, 89, 90, 3, 124, 6, 113, 221, 51, 183,
    87, 172, 2, 24, 117, 11, 200, 163, 234, 68, 149, 22, 116, 37, 103, 40,
    252, 134, 76, 71, 139, 237, 175, 133, 39, 4, 225, 42, 34, 249, 26, 18,
    17, 99, 7, 233, 122, 203, 78, 69, 72, 70, 213, 29, 235, 145, 91, 106,
    155, 62, 204, 154, 141, 126, 214, 243, 177, 140, 36, 77, 217, 247, 115, 49,
    219, 16, 193, 146, 45, 5, 19, 218, 182, 153, 138, 86, 159, 25, 238, 216,
    212, 38, 232, 208, 9, 13, 119, 47, 92, 224, 12, 181, 73, 21, 246, 35,
    195, 240, 15, 244, 60, 109, 102, 223, 253, 242, 147, 66, 30, 83, 210, 48,
    125, 201, 206, 167, 186, 188, 197, 143, 131, 27, 215, 251, 104, 43, 158, 162,
    41, 132, 226, 50, 101, 152, 173, 187, 107, 112, 56, 20, 254, 114, 111, 136,
    192, 59, 88, 54, 97, 151, 194, 128, 28, 129, 165, 79, 44, 53, 227, 179,
    239, 196, 110, 176, 184, 189, 245, 82, 174, 207, 148, 169, 185, 33, 23, 105,
    75, 171, 166, 191, 228, 118, 1, 178, 130, 10, 135, 57, 205, 80, 150, 123,
    222, 64, 160, 95, 229, 93, 85, 236, 250, 168, 164, 52, 161, 137, 202, 255,
    0, 199, 241, 157, 67, 220, 231, 96, 84, 142, 180, 65, 108, 8, 198, 156,
    74, 170, 31, 61, 58, 230, 144, 14, 121, 32, 94, 190, 120, 63, 100, 211,
    98, 55, 81, 127, 248, 209, 46, 89, 90, 3, 124, 6, 113, 221, 51, 183,
    87, 172, 2, 24, 117, 11, 200, 163, 234, 68, 149, 22, 116, 37, 103, 40,
    252, 134, 76, 71, 139, 237, 175, 133, 39, 4, 225, 42, 34, 249, 26, 18,
    17, 99, 7, 233, 122, 203, 78, 69, 72, 70, 213, 29, 235, 145, 91, 106,
    155, 62, 204, 154, 141, 126, 214, 243, 177, 140, 36, 77, 217, 247, 115, 49,
    219, 16, 193, 146, 45, 5, 19, 218, 182, 153, 138, 86, 159, 25, 238, 216,
    212, 38, 232, 208, 9, 13, 119, 47, 92, 224, 12, 181, 73, 21, 246, 35
);

float noise_simplex_grad(int hash, float x, float y, float z) {
    int h = hash & 15;

    float u = (h < 8) ? x : y;
    float v;
    if (h < 4) {
        v = y;
    } else if (h == 12 || h == 14) {
        v = x;
    } else {
        v = z;
    }

    float r1 = ((h & 1) == 0) ? -u : u;
    float r2 = ((h & 2) == 0) ? -v : v;

    return r1 + r2;
}

// One octave of simplex noise, ported from pynoise.noisemodule.Simplex.
// get_value's inner loop body. `seed` is folded into the permutation
// lookups via XOR (see fidelity caveat at the top of this file).
float noise_simplex_octave(vec3 p, int seed) {
    const float F3 = 1.0 / 3.0;
    const float G3 = 1.0 / 6.0;

    float s = (p.x + p.y + p.z) * F3;
    float xs = p.x + s;
    float ys = p.y + s;
    float zs = p.z + s;

    if (xs == 0.0) xs = -1.0;
    if (ys == 0.0) ys = -1.0;
    if (zs == 0.0) zs = -1.0;

    int i = int(floor(xs));
    int j = int(floor(ys));
    int k = int(floor(zs));

    float t = float(i + j + k) * G3;
    float x0 = p.x - (float(i) - t);
    float y0 = p.y - (float(j) - t);
    float z0 = p.z - (float(k) - t);

    ivec3 c1, c2;
    if (x0 >= y0) {
        if (y0 >= z0) { c1 = ivec3(1, 0, 0); c2 = ivec3(1, 1, 0); }
        else if (x0 >= z0) { c1 = ivec3(1, 0, 0); c2 = ivec3(1, 0, 1); }
        else { c1 = ivec3(0, 0, 1); c2 = ivec3(1, 0, 1); }
    } else {
        if (y0 < z0) { c1 = ivec3(0, 0, 1); c2 = ivec3(0, 1, 1); }
        else if (x0 < z0) { c1 = ivec3(0, 1, 0); c2 = ivec3(0, 1, 1); }
        else { c1 = ivec3(0, 1, 0); c2 = ivec3(1, 1, 0); }
    }

    float x1 = x0 - float(c1.x) + G3;
    float y1 = y0 - float(c1.y) + G3;
    float z1 = z0 - float(c1.z) + G3;

    float x2 = x0 - float(c2.x) + 2.0 * G3;
    float y2 = y0 - float(c2.y) + 2.0 * G3;
    float z2 = z0 - float(c2.z) + 2.0 * G3;

    float x3 = x0 - 1.0 + 3.0 * G3;
    float y3 = y0 - 1.0 + 3.0 * G3;
    float z3 = z0 - 1.0 + 3.0 * G3;

    int ii = (i ^ seed) & 0xff;
    int jj = (j ^ seed) & 0xff;
    int kk = (k ^ seed) & 0xff;

    float n0 = 0.0;
    float t0 = 0.6 - x0 * x0 - y0 * y0 - z0 * z0;
    if (t0 >= 0.0) {
        t0 *= t0;
        int h0 = SIMPLEX_PERM[ii + SIMPLEX_PERM[jj + SIMPLEX_PERM[kk]]];
        n0 = t0 * t0 * noise_simplex_grad(h0, x0, y0, z0);
    }

    float n1 = 0.0;
    float t1 = 0.6 - x1 * x1 - y1 * y1 - z1 * z1;
    if (t1 >= 0.0) {
        t1 *= t1;
        int h1 = SIMPLEX_PERM[ii + c1.x + SIMPLEX_PERM[jj + c1.y + SIMPLEX_PERM[kk + c1.z]]];
        n1 = t1 * t1 * noise_simplex_grad(h1, x1, y1, z1);
    }

    float n2 = 0.0;
    float t2 = 0.6 - x2 * x2 - y2 * y2 - z2 * z2;
    if (t2 >= 0.0) {
        t2 *= t2;
        int h2 = SIMPLEX_PERM[ii + c2.x + SIMPLEX_PERM[jj + c2.y + SIMPLEX_PERM[kk + c2.z]]];
        n2 = t2 * t2 * noise_simplex_grad(h2, x2, y2, z2);
    }

    float n3 = 0.0;
    float t3 = 0.6 - x3 * x3 - y3 * y3 - z3 * z3;
    if (t3 >= 0.0) {
        t3 *= t3;
        int h3 = SIMPLEX_PERM[ii + 1 + SIMPLEX_PERM[jj + 1 + SIMPLEX_PERM[kk + 1]]];
        n3 = t3 * t3 * noise_simplex_grad(h3, x3, y3, z3);
    }

    return 32.0 * (n0 + n1 + n2 + n3);
}

// Simplex fBm, ported from pynoise.noisemodule.Simplex.get_value. Note
// pynoise does NOT vary the seed per octave here (unlike Perlin/Billow/
// RidgedMulti) -- the permutation table is fixed per instance.
float noise_simplex_fbm(vec3 p, int octaves, float frequency, float lacunarity, float persistence, int seed) {
    float value = 0.0;
    float cur_persistence = 1.0;

    p *= frequency;

    for (int i = 0; i < 30; i++) {
        if (i >= octaves) {
            break;
        }

        value += noise_simplex_octave(p, seed) * cur_persistence;

        p *= lacunarity;
        cur_persistence *= persistence;
    }

    return value;
}

// pynoise.interpolators.cubic_interp, used by the Curve combinator node.
float noise_cubic_interp(float n0, float n1, float n2, float n3, float a) {
    float p = (n3 - n2) - (n0 - n1);
    float q = (n0 - n1) - p;
    float r = n2 - n0;
    float s = n1;

    return (p * a * a * a) + (q * a * a) + (r * a) + s;
}
