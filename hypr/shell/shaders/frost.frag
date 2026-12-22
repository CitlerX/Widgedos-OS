#version 440
// Widgdows glass on the desktop: the frosted wallpaper seen through a rounded pane with a quiet tint.
// No bending, rim or glow: one calm material (design-direction.md).
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 itemSize;    // size of the pane in pixels
    vec2 origin;      // top-left of the pane on the screen, in pixels
    vec2 screenSize;  // size of the screen in pixels
    float radius;     // corner radius
    vec4 tint;        // the glass colour, a = how much it covers the wallpaper
};
layout(binding = 1) uniform sampler2D srcTex;

float box(vec2 p, vec2 b, float r) {
    vec2 q = abs(p) - b + r;
    return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

void main() {
    vec2 half_ = itemSize * 0.5;
    vec2 p = qt_TexCoord0 * itemSize - half_;
    float d = box(p, half_, min(radius, min(half_.x, half_.y)));
    vec3 col = texture(srcTex, (origin + qt_TexCoord0 * itemSize) / screenSize).rgb;
    col = mix(col, tint.rgb, tint.a);
    float shape = clamp(0.5 - d, 0.0, 1.0);
    fragColor = vec4(col, 1.0) * shape * qt_Opacity;
}
