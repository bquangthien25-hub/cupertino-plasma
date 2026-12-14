#version 440
// Liquid Glass kiểu macOS Tahoe, phủ lên nền kính (đã được Hyprland làm mờ phía sau).
// Không lấy mẫu ảnh phía sau: chỉ vẽ ánh sáng của tấm kính, nên rẻ và không chập chờn khi
// cửa sổ phía dưới thay đổi.
//   • viền sáng phản chiếu: mép hướng về nguồn sáng (trên-trái) sáng nhất, mép đối diện sáng nhẹ
//   • dải khúc xạ: vệt sáng mềm ngay trong mép, như ánh sáng bị bẻ cong qua mép kính dày
//   • chiều sâu: mép trong phía khuất tối nhẹ; bóng mặt kính sáng dần lên phía trên
// Biên dịch: tools/build-shaders.sh  (qsb → liquidglass.frag.qsb)
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 boxSize;        // kích thước tấm kính (px logic)
    float radius;     // bo góc (px logic)
    float dark;       // 1 = giao diện tối
    float strength;   // 0..1
};

float sdRound(vec2 p, vec2 b, float r) {
    vec2 q = abs(p) - b + r;
    return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

void main() {
    vec2 half_ = boxSize * 0.5;
    vec2 p = qt_TexCoord0 * boxSize - half_;
    float r = min(radius, min(half_.x, half_.y));
    float d = sdRound(p, half_, r);                       // < 0: bên trong
    float inside = clamp(0.5 - d, 0.0, 1.0);              // khử răng cưa 1 px
    if (inside <= 0.0) { fragColor = vec4(0.0); return; }

    // pháp tuyến hướng ra ngoài, từ đạo hàm của SDF
    vec2 e = vec2(0.5, 0.0);
    vec2 n = vec2(sdRound(p + e.xy, half_, r) - sdRound(p - e.xy, half_, r),
                  sdRound(p + e.yx, half_, r) - sdRound(p - e.yx, half_, r));
    n = n / max(length(n), 1e-4);
    float depth = max(-d, 0.0);                           // khoảng cách vào trong từ mép

    vec2 L = normalize(vec2(-0.55, -0.85));               // nguồn sáng trên-trái (y hướng xuống)
    float facing = dot(n, L);
    float lit = pow(max(facing, 0.0), 1.6);
    float back = pow(max(-facing, 0.0), 2.2);

    float rim = exp(-depth / 1.8) * (0.3 + 1.0 * lit + 0.55 * back);
    float band = exp(-pow((depth - 7.0) / 6.0, 2.0)) * (0.26 * lit + 0.11 * back);
    float sheen = (1.0 - qt_TexCoord0.y) * (dark > 0.5 ? 0.05 : 0.08) * smoothstep(0.0, 14.0, depth);
    float shade = exp(-depth / 9.0) * (1.0 - lit) * (dark > 0.5 ? 0.16 : 0.08);

    float white = clamp(rim + band + sheen, 0.0, 1.0) * strength;
    float black = clamp(shade, 0.0, 1.0) * strength * (1.0 - white);
    // alpha đã nhân trước: phần trắng cộng sáng, phần đen chỉ làm tối
    fragColor = vec4(vec3(white), white + black) * inside * qt_Opacity;
}
