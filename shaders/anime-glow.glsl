//!PARAM peak
//!DESC How bright pure white may get, in nits (203 = no change)
//!TYPE float
//!MINIMUM 203
//!MAXIMUM 1000
400.0

//!PARAM start
//!DESC From which part of normal white the glow starts
//!TYPE float
//!MINIMUM 0.05
//!MAXIMUM 0.95
0.3

//!PARAM split
//!DESC 1 = to compare: the left half stays normal, with a line in the middle
//!TYPE float
//!MINIMUM 0.0
//!MAXIMUM 1.0
0.0

//!PARAM clean
//!DESC Takes static out of the picture: how different in colour a dot may be to be cleaned (0 = off)
//!TYPE float
//!MINIMUM 0.0
//!MAXIMUM 0.1
0.0072

//!HOOK OUTPUT
//!BIND HOOKED
//!DESC StremBloom: let the bright parts of normal (SDR) video glow

// The picture arrives as PQ (SMPTE ST 2084) with normal white at 203 nits (ITU-R BT.2408).
// Everything darker than `start` stays exactly as it was. Red, green and blue get the same
// factor, so the colour itself does not change.
#define WHITE 203.0

// Linear BT.2020 to BT.709 (ITU-R BT.2087), written per column.
const mat3 TO_BT709 = mat3( 1.6605, -0.1246, -0.0182,
                           -0.5876,  1.1329, -0.1006,
                           -0.0728, -0.0083,  1.1187);

vec3 pq_to_nits(vec3 e) {
    vec3 p = pow(clamp(e, 0.0, 1.0), vec3(32.0 / 2523.0));
    return 10000.0 * pow(max(p - 0.8359375, 0.0) / (18.8515625 - 18.6875 * p), vec3(16384.0 / 2610.0));
}

vec3 nits_to_pq(vec3 n) {
    vec3 y = pow(clamp(n / 10000.0, 0.0, 1.0), vec3(2610.0 / 16384.0));
    return pow((0.8359375 + 18.8515625 * y) / (1.0 + 18.6875 * y), vec3(2523.0 / 32.0));
}

// How far the brightest of red, green and blue is open in the video itself (BT.709), so that a
// full red or blue glows as much as white. In BT.2020 those look darker than they are.
float level_of(vec3 color) {
    vec3 video = TO_BT709 * pq_to_nits(color);
    return log(max(max(video.r, max(video.g, video.b)) / WHITE, 0.001));
}

vec4 hook() {
    vec4 color = HOOKED_tex(HOOKED_pos);
    if (split > 0.5) {
        float x = HOOKED_pos.x - 0.5;
        if (abs(x) < 1.5 * HOOKED_pt.x)
            return vec4(0.0, 0.0, 0.0, 1.0);
        if (x < 0.0)
            return color;
    }
    float here = level_of(color.rgb);
    // Dark parts get no glow, only the cleaning.
    if (clean <= 0.0 && here <= log(start) - 3.0 * 0.25)
        return color;

    // The glow follows the average of the dots around it that look alike. So static in the video
    // gets brighter together with its surroundings, but does not stand out more.
    float sum = 0.0, weights = 0.0;
    vec4 calm = vec4(color.rgb, 1.0);
    for (int y = -2; y <= 2; y++) {
        for (int x = -2; x <= 2; x++) {
            vec3 other = HOOKED_tex(HOOKED_pos + 2.0 * vec2(x, y) * HOOKED_pt).rgb;
            float near = level_of(other);
            float unlike = (near - here) / 0.25;
            float weight = exp(-unlike * unlike);
            sum += weight * near;
            weights += weight;
            if (clean > 0.0) {
                vec3 far = (other - color.rgb) / clean;
                calm += exp(-dot(far, far)) * vec4(other, 1.0);
            }
        }
    }
    // Even steps for the eye (log), from no glow at start to all of it at white.
    float glow = smoothstep(0.0, 1.0, 1.0 - (sum / weights) / log(start));
    color.rgb = nits_to_pq(pq_to_nits(calm.rgb / calm.a) * pow(peak / WHITE, glow));
    return color;
}
