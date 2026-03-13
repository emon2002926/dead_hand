#include <flutter/runtime_effect.glsl>

uniform float uTime;
uniform float uCenterX;
uniform float uCenterY;
uniform float uWidth;
uniform float uHeight;

out vec4 fragColor;

// ── Noise ─────────────────────────────────────────────────────────────────────

float hash(vec2 p) {
  p = fract(p * vec2(234.34, 435.345));
  p += dot(p, p + 34.23);
  return fract(p.x * p.y);
}

float noise(vec2 p) {
  vec2 i = floor(p);
  vec2 f = fract(p);
  // Hermite smoothstep
  vec2 u = f * f * (3.0 - 2.0 * f);
  return mix(
    mix(hash(i),              hash(i + vec2(1,0)), u.x),
    mix(hash(i + vec2(0,1)), hash(i + vec2(1,1)), u.x),
    u.y
  );
}

// 2 octaves only — enough detail, mobile-safe
float fbm(vec2 p) {
  return noise(p) * 0.6 + noise(p * 2.1 + vec2(1.7, 9.2)) * 0.4;
}

// ── Main ──────────────────────────────────────────────────────────────────────

void main() {
  vec2 fc = FlutterFragCoord().xy;

  // Early spatial discard — skip math for pixels clearly outside fire rect.
  // This is the biggest GPU win: most screen pixels exit here for free.
  float halfW = uWidth * 0.6;
  float top   = uCenterY - uHeight * 1.1;
  float bot   = uCenterY + uHeight * 0.15;
  if (fc.x < uCenterX - halfW || fc.x > uCenterX + halfW ||
      fc.y < top               || fc.y > bot) {
    fragColor = vec4(0.0);
    return;
  }

  vec2 uv;
  uv.x = (fc.x - uCenterX) / (uWidth * 0.5);
  uv.y = (uCenterY - fc.y)  / uHeight;        // +Y = up

  // Tight UV discard after normalizing
  if (abs(uv.x) > 1.2 || uv.y < -0.1 || uv.y > 1.4) {
    fragColor = vec4(0.0);
    return;
  }

  // Animated noise — scrolls upward
  vec2 noiseUV = vec2(uv.x * 1.8, uv.y * 2.2 - uTime * 1.6)
                 + vec2(uTime * 0.3, 0.0);
  float n = fbm(noiseUV);

  // Shape mask
  float edgeFalloff   = pow(max(1.0 - abs(uv.x), 0.001), 0.6);
  float heightFalloff = 1.0 - smoothstep(0.0, 1.0, uv.y);
  float baseFalloff   = smoothstep(-0.1, 0.15, uv.y);
  float shape         = edgeFalloff * heightFalloff * baseFalloff;

  float fire = clamp(n * shape * 1.6, 0.0, 1.0);

  // Discard near-invisible pixels before color math
  if (fire < 0.05) {
    fragColor = vec4(0.0);
    return;
  }

  // ── Color ramp ─────────────────────────────────────────────────────────────
  vec3 col;
  if (fire > 0.85) {
    col = mix(vec3(1.0, 0.9, 0.5), vec3(1.0, 1.0, 1.0), (fire - 0.85) / 0.15);
  } else if (fire > 0.6) {
    col = mix(vec3(1.0, 0.4, 0.0), vec3(1.0, 0.9, 0.5), (fire - 0.6) / 0.25);
  } else if (fire > 0.3) {
    col = mix(vec3(0.8, 0.1, 0.0), vec3(1.0, 0.4, 0.0), (fire - 0.3) / 0.3);
  } else {
    col = mix(vec3(0.0), vec3(0.8, 0.1, 0.0), fire / 0.3);
  }

  float alpha = clamp(fire * shape * 1.2, 0.0, 1.0);
  fragColor = vec4(col * alpha, alpha);
}
