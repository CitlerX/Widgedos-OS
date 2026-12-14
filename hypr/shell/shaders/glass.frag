#version 440
// Widgdows liquid glass: a rounded pane that bends the wallpaper behind it at its curved edge,
// with a little colour fringing and a bright rim where the light hits it.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 itemSize;    // size of the pane in pixels
    vec2 origin;      // top-left of the pane on the screen, in pixels
    vec2 screenSize;  // size of the screen in pixels
    float radius;     // corner radius
    float bezel;      // width of the curved edge
    float refraction; // how far the edge bends the picture, in pixels
    float tint;       // milky white
    float dark;       // darken (for readable text)
    float fill;       // see-through mode: how solid the pane is
    float useSrc;     // 1 = bend the wallpaper texture, 0 = see-through (blurred by Hyprland)
    float pressed;    // 0..1 extra glow when touched
    vec4 hue;         // coloured glass (Orchard widgets): rgb colour, a = strength
    float reduce;     // 1 = "Reduce transparency": nearly solid panes
};
layout(binding = 1) uniform sampler2D srcTex;

float box(vec2 p, vec2 b, float r) {
    vec2 q = abs(p) - b + r;
    return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

void main() {
    vec2 half_ = itemSize * 0.5;
    vec2 p = qt_TexCoord0 * itemSize - half_;
    float r = min(radius, min(half_.x, half_.y));
    float d = box(p, half_, r);
    vec2 n = vec2(box(p + vec2(1.0, 0.0), half_, r) - box(p - vec2(1.0, 0.0), half_, r),
                  box(p + vec2(0.0, 1.0), half_, r) - box(p - vec2(0.0, 1.0), half_, r));
    n = n / max(length(n), 1e-4);

    float edge = clamp(1.0 + d / bezel, 0.0, 1.0);          // 0 in the middle, 1 at the rim
    float curve = 1.0 - sqrt(max(1.0 - edge * edge, 0.0));  // round glass profile
    vec2 lightDir = normalize(vec2(-0.55, -1.0));
    float lit = max(dot(n, lightDir), 0.0);
    float back = max(dot(n, -lightDir), 0.0);

    vec3 col;
    float alpha;
    if (useSrc > 0.5) {
        vec2 at = origin + qt_TexCoord0 * itemSize;
        vec2 shift = -n * curve * refraction;
        col.r = texture(srcTex, (at + shift * 1.08) / screenSize).r;
        col.g = texture(srcTex, (at + shift) / screenSize).g;
        col.b = texture(srcTex, (at + shift * 0.92) / screenSize).b;
        vec3 h = hue.rgb * (1.12 - 0.30 * qt_TexCoord0.y);   // a little lighter at the top
        col = mix(col, h, hue.a);
        col = mix(col, vec3(1.0), tint) * (1.0 - dark);
        col = mix(col, mix(vec3(0.11), hue.rgb * 0.5, hue.a), reduce * 0.85);
        alpha = 1.0;
    } else {
        col = mix(vec3(mix(0.06, 1.0, tint)), hue.rgb * (1.12 - 0.30 * qt_TexCoord0.y), hue.a);
        alpha = mix(fill + hue.a * 0.30 + curve * 0.10, 0.94, reduce);
    }
    // light on the glass: a bright thin rim (stronger where the light comes from), a soft inner glow
    float rim = smoothstep(1.6, 0.0, abs(d + 0.9));
    float glow = pow(edge, 2.6);
    vec3 light = vec3(1.0) * (rim * (0.28 + 0.62 * lit + 0.22 * back) + glow * (0.05 + 0.10 * lit) + pressed * 0.08);
    col += light;
    alpha = clamp(alpha + rim * (0.35 + 0.5 * lit) + glow * 0.06 + pressed * 0.06, 0.0, 1.0);

    float shape = clamp(0.5 - d, 0.0, 1.0);   // smooth outline
    fragColor = vec4(col * alpha, alpha) * shape * qt_Opacity;
}
