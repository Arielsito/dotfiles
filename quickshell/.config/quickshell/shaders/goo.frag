#version 440
// The bar's background: 3 rounded boxes merged with a smooth union (metaballs).
// k = how far the "goo" reaches: 0 = hard shapes, >0 = a neck forms between close shapes.
// The "ceiling" is a box above the screen edge; merging with it (kTop) gives the
// attached / notch look with concave corners.
// Compile: /usr/lib/qt6/bin/qsb --qt6 -o goo.frag.qsb goo.frag

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 size;
    vec4 boxA; // x, y, w, h
    vec4 boxB;
    vec4 boxC;
    float radA;
    float radB;
    float radC;
    float k;
    vec4 ceiling;
    float kTop;
    vec4 color;
};

float roundBox(vec2 p, vec4 r, float rad) {
    vec2 half_ = r.zw * 0.5;
    rad = min(rad, min(half_.x, half_.y));
    vec2 q = abs(p - (r.xy + half_)) - half_ + rad;
    return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - rad;
}

float smin(float a, float b, float k) {
    if (k <= 0.0) return min(a, b);
    float h = clamp(0.5 + 0.5 * (b - a) / k, 0.0, 1.0);
    return mix(b, a, h) - k * h * (1.0 - h);
}

void main() {
    vec2 p = qt_TexCoord0 * size;
    float d = smin(smin(roundBox(p, boxA, radA), roundBox(p, boxB, radB), k), roundBox(p, boxC, radC), k);
    d = smin(d, roundBox(p, ceiling, 0.0), kTop);
    float alpha = clamp(0.5 - d, 0.0, 1.0); // 1px antialiased edge
    fragColor = color * alpha * qt_Opacity;
}
