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

//!HOOK OUTPUT
//!BIND HOOKED
//!DESC StremGlow: let the bright parts of normal (SDR) video glow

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

vec4 hook() {
    vec4 color = HOOKED_tex(HOOKED_pos);
    if (split > 0.5) {
        float x = HOOKED_pos.x - 0.5;
        if (abs(x) < 1.5 * HOOKED_pt.x)
            return vec4(0.0, 0.0, 0.0, 1.0);
        if (x < 0.0)
            return color;
    }
    vec3 nits = pq_to_nits(color.rgb);
    // How far the brightest of red, green and blue is open in the video itself (BT.709), so that a
    // full red or blue glows as much as white. In BT.2020 those look darker than they are.
    vec3 video = TO_BT709 * nits;
    float level = max(video.r, max(video.g, video.b)) / WHITE;
    if (level <= start)
        return color;
    // Even steps for the eye (log): a steeper rise makes the grain in the video stand out.
    float glow = smoothstep(0.0, 1.0, log(level / start) / log(1.0 / start));
    color.rgb = nits_to_pq(nits * pow(peak / WHITE, glow));
    return color;
}
