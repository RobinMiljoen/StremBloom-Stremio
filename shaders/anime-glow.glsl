//!PARAM peak
//!DESC How bright pure white may get, in nits (203 = no change)
//!TYPE float
//!MINIMUM 203
//!MAXIMUM 1000
400.0

//!PARAM start
//!DESC From which part of normal white the glow starts
//!TYPE float
//!MINIMUM 0.0
//!MAXIMUM 0.95
0.5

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
    float level = max(nits.r, max(nits.g, nits.b)) / WHITE;
    if (level <= start)
        return color;
    float glow = smoothstep(start, 1.0, level);
    color.rgb = nits_to_pq(nits * mix(1.0, peak / WHITE, glow));
    return color;
}
