#version 440

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec4 ink;
};

layout(binding = 1) uniform sampler2D source;

// Pale test
float pale(vec3 c) {
    float light = dot(c, vec3(0.2126, 0.7152, 0.0722));
    float sat = max(c.r, max(c.g, c.b)) - min(c.r, min(c.g, c.b));
    return smoothstep(0.62, 0.8, light) * (1.0 - smoothstep(0.12, 0.3, sat));
}

void main() {
    // Whole icon
    float whites = 0.0;
    float total = 0.0;
    for (int x = 0; x < 8; ++x) {
        for (int y = 0; y < 8; ++y) {
            vec4 s = texture(source, (vec2(x, y) + 0.5) / 8.0);
            if (s.a > 0.05) {
                whites += s.a * pale(s.rgb / s.a);
                total += s.a;
            }
        }
    }
    float mono = total > 0.0 ? smoothstep(0.7, 0.85, whites / total) : 0.0;

    // Recolor
    vec4 c = texture(source, qt_TexCoord0);
    vec3 rgb = c.a > 0.0 ? c.rgb / c.a : vec3(0.0);
    rgb = mix(rgb, ink.rgb, pale(rgb) * mono);
    fragColor = vec4(rgb * c.a, c.a) * qt_Opacity;
}
