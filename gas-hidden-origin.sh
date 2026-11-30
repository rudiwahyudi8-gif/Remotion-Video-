#!/usr/bin/env bash
set -e

cd /workspaces/Remotion-Video-/my-video
mkdir -p public/fonts src out

echo ">>> 1/5 Memastikan format 9:16 (15 detik, 30fps) di src/Root.tsx..."
cat << 'EOF' > src/Root.tsx
import React from "react";
import { Composition } from "remotion";
import { MyComposition } from "./Composition";

export const RemotionRoot: React.FC = () => {
  return (
    <>
      <Composition
        id="MyComp"
        component={MyComposition}
        durationInFrames={450}
        fps={30}
        width={1080}
        height={1920}
      />
    </>
  );
};
EOF

echo ">>> 2/5 Memeriksa mesin suara narasi Inggris (edge-tts)..."
python3 -c "import edge_tts" 2>/dev/null || python3 -m pip install --break-system-packages -q edge-tts || python3 -m pip install -q edge-tts

echo ">>> 3/5 Membuat 4 narasi Inggris, Sound FX, dan Dark BGM..."
python3 -m edge_tts --voice en-US-ChristopherNeural --rate=+12% \
  --text "Built six thousand years before Stonehenge. Historians still can't explain how." \
  --write-media public/vo1.mp3

python3 -m edge_tts --voice en-US-ChristopherNeural --rate=+12% \
  --text "Gobekli Tepe dates to ninety-six hundred BC, before writing or metal tools." \
  --write-media public/vo2.mp3

python3 -m edge_tts --voice en-US-ChristopherNeural --rate=+12% \
  --text "Its builders carved twenty-ton pillars, then deliberately buried the entire site." \
  --write-media public/vo3.mp3

python3 -m edge_tts --voice en-US-ChristopherNeural --rate=+12% \
  --text "Ninety-five percent is still underground. What did they hide? Follow for Part 2." \
  --write-media public/vo4.mp3

cat << 'PYEOF' > make_audio.py
import math
import struct
import wave
import random

SR = 44100
DUR = 15.0
N = int(SR * DUR)

def write_wav(path, samples):
    with wave.open(path, 'w') as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(SR)
        data = bytearray()
        for s in samples:
            s = max(-0.95, min(0.95, s))
            data += struct.pack('<h', int(s * 32767))
        wf.writeframes(data)

# 1. Dark Mystery Ambient Drone BGM (15s)
bgm = [0.0] * N
for i in range(N):
    t = i / SR
    env = min(1.0, t / 0.8) * min(1.0, (DUR - t) / 1.2)
    lfo = 0.75 + 0.25 * math.sin(2 * math.pi * 0.22 * t)
    val = (
        0.35 * math.sin(2 * math.pi * 55.0 * t) +
        0.25 * math.sin(2 * math.pi * 110.0 * t + 0.5 * math.sin(2 * math.pi * 0.15 * t)) +
        0.15 * math.sin(2 * math.pi * 130.81 * t) +
        0.12 * math.sin(2 * math.pi * 164.81 * t) * (0.5 + 0.5 * math.sin(2 * math.pi * 0.35 * t))
    )
    bgm[i] = val * env * lfo * 0.45

write_wav("public/bgm.wav", bgm)

# 2. Synchronized Cinematic SFX Track (15s)
sfx = [0.0] * N
rng = random.Random(42)

def add_boom(start_s, dur_s=1.4, amp=0.85, f_start=115.0, f_end=28.0):
    idx0 = int(start_s * SR)
    length = int(dur_s * SR)
    phase = 0.0
    for k in range(length):
        idx = idx0 + k
        if idx >= N:
            break
        u = k / length
        freq = f_end + (f_start - f_end) * math.exp(-5.0 * u)
        phase += 2 * math.pi * freq / SR
        env = min(1.0, k / (0.015 * SR)) * math.exp(-3.2 * u)
        sfx[idx] += math.sin(phase) * env * amp

def add_whoosh(start_s, dur_s=0.6, amp=0.45):
    idx0 = int(start_s * SR)
    length = int(dur_s * SR)
    lp = 0.0
    for k in range(length):
        idx = idx0 + k
        if idx >= N:
            break
        u = k / length
        env = math.sin(math.pi * u) ** 1.5
        alpha = 0.03 + 0.22 * math.sin(math.pi * u)
        noise = rng.uniform(-1.0, 1.0)
        lp = lp + alpha * (noise - lp)
        sfx[idx] += lp * env * amp * 2.2

def add_tick(start_s, amp=0.35, freq=1400.0):
    idx0 = int(start_s * SR)
    length = int(0.035 * SR)
    for k in range(length):
        idx = idx0 + k
        if idx >= N:
            break
        u = k / length
        env = math.exp(-12.0 * u)
        sfx[idx] += math.sin(2 * math.pi * freq * (k / SR)) * env * amp

def add_scan(start_s, dur_s=2.8, amp=0.35):
    idx0 = int(start_s * SR)
    length = int(dur_s * SR)
    phase = 0.0
    for k in range(length):
        idx = idx0 + k
        if idx >= N:
            break
        u = k / length
        env = math.sin(math.pi * u) ** 0.7
        freq = 320.0 + 260.0 * u + 35.0 * math.sin(2 * math.pi * 6.0 * (k / SR))
        phase += 2 * math.pi * freq / SR
        sfx[idx] += (0.6 * math.sin(phase) + 0.4 * math.sin(2 * phase)) * env * amp

def add_riser(start_s, dur_s=1.8, amp=0.55):
    idx0 = int(start_s * SR)
    length = int(dur_s * SR)
    phase = 0.0
    lp = 0.0
    for k in range(length):
        idx = idx0 + k
        if idx >= N:
            break
        u = k / length
        env = (u ** 1.8) * min(1.0, (1.0 - u) * 20.0)
        freq = 90.0 + 480.0 * (u ** 2.2)
        phase += 2 * math.pi * freq / SR
        noise = rng.uniform(-1.0, 1.0)
        lp = lp + (0.04 + 0.3 * u) * (noise - lp)
        sfx[idx] += (0.65 * math.sin(phase) + 0.7 * lp) * env * amp

add_boom(0.02, dur_s=1.5, amp=0.85)
add_whoosh(0.0, dur_s=0.5, amp=0.35)

add_whoosh(3.35, dur_s=0.55, amp=0.45)
t_tick = 3.75
step = 0
while t_tick <= 5.55:
    add_tick(t_tick, amp=0.32, freq=1200.0 + step * 35.0)
    t_tick += 0.095
    step += 1
add_boom(5.60, dur_s=0.7, amp=0.45, f_start=95.0, f_end=40.0)

add_whoosh(7.35, dur_s=0.55, amp=0.45)
add_scan(7.75, dur_s=2.6, amp=0.30)
add_riser(9.8, dur_s=1.7, amp=0.50)

add_boom(11.5, dur_s=1.8, amp=0.90, f_start=125.0, f_end=26.0)
add_tick(12.9, amp=0.40, freq=880.0)

write_wav("public/sfx.wav", sfx)
PYEOF
python3 make_audio.py

echo ">>> 4/5 Memasang Brand Kit Hidden Origin (Oranye Tua, Montserrat EB, Montserrat, Logo Pojok Kanan Atas)..."
cat << 'EOF' > src/brand.tsx
import React, { useEffect, useState } from "react";
import {
  AbsoluteFill,
  continueRender,
  delayRender,
  staticFile,
  useCurrentFrame,
} from "remotion";

export const BRAND = {
  // Latar belakang oranye tua khas Hidden Origin
  bgGradient:
    "radial-gradient(circle at 50% 32%, #7C2D12 0%, #431407 52%, #1C0802 100%)",
  gold: "#FACC15",
  amber: "#FB923C",
  cream: "#FEF3C7",
  cyan: "#38BDF8",
  white: "#FFFFFF",
  // Font Judul: Montserrat ExtraBold (Monsera EB)
  titleFont: "'Montserrat', system-ui, sans-serif",
  titleWeight: 800 as const,
  // Font Overlay: Montserrat (Monsera)
  overlayFont: "'Montserrat', system-ui, sans-serif",
  overlayWeight: 500 as const,
  // Font Logo: Mizzel (otomatis fallback ke Cinzel jika file Mizzel.ttf belum diupload)
  logoFont: "'Mizzel', 'Cinzel', Georgia, serif",
};

export const useHiddenOriginFonts = (hasLocalMizzel: boolean) => {
  const [handle] = useState(() => delayRender("Loading Hidden Origin fonts"));

  useEffect(() => {
    let finished = false;
    const done = () => {
      if (!finished) {
        finished = true;
        continueRender(handle);
      }
    };

    const timeout = setTimeout(done, 6000);

    const styleEl = document.createElement("style");
    let css = "";
    if (hasLocalMizzel) {
      css += `
        @font-face {
          font-family: 'Mizzel';
          src: url('${staticFile("fonts/Mizzel.ttf")}') format('truetype');
          font-weight: 400 900;
          font-style: normal;
        }
      `;
    }
    styleEl.innerHTML = css;
    document.head.appendChild(styleEl);

    const link = document.createElement("link");
    link.rel = "stylesheet";
    link.href =
      "https://fonts.googleapis.com/css2?family=Cinzel:wght@700;900&family=Montserrat:wght@400;500;600;700;800&display=swap";
    document.head.appendChild(link);

    const loadAll = async () => {
      try {
        await Promise.all([
          document.fonts.load("800 72px Montserrat"),
          document.fonts.load("600 42px Montserrat"),
          document.fonts.load("500 36px Montserrat"),
          document.fonts.load("700 32px Cinzel"),
          hasLocalMizzel ? document.fonts.load("700 32px Mizzel") : Promise.resolve(),
        ]);
      } catch {
        // fallback gracefully
      } finally {
        clearTimeout(timeout);
        done();
      }
    };

    link.onload = loadAll;
    link.onerror = done;

    return () => {
      clearTimeout(timeout);
    };
  }, [handle, hasLocalMizzel]);
};

export const HiddenOriginBackground: React.FC = () => {
  const frame = useCurrentFrame();
  const dots = Array.from({ length: 18 }, (_, i) => {
    const x = ((i * 73 + 17) % 92) + 4;
    const baseY = (i * 59 + 11) % 100;
    const y = (baseY - frame * (0.08 + (i % 4) * 0.03) + 100) % 100;
    const size = 4 + (i % 4) * 3;
    const opacity = 0.14 + ((Math.sin(frame * 0.06 + i) + 1) / 2) * 0.3;
    return { x, y, size, opacity };
  });

  return (
    <AbsoluteFill
      style={{
        background: BRAND.bgGradient,
        pointerEvents: "none",
      }}
    >
      {/* Vignette gelap halus di tepi agar teks tetap kontras */}
      <AbsoluteFill
        style={{
          background:
            "radial-gradient(circle at 50% 50%, transparent 45%, rgba(12, 4, 1, 0.65) 100%)",
        }}
      />
      {dots.map((d, idx) => (
        <div
          key={idx}
          style={{
            position: "absolute",
            left: `${d.x}%`,
            top: `${d.y}%`,
            width: d.size,
            height: d.size,
            borderRadius: "50%",
            backgroundColor: BRAND.gold,
            opacity: d.opacity,
            boxShadow: `0 0 12px ${BRAND.amber}`,
          }}
        />
      ))}
    </AbsoluteFill>
  );
};

export const HiddenOriginLogo: React.FC = () => {
  return (
    <div
      style={{
        position: "absolute",
        top: 118,
        right: 64,
        display: "flex",
        alignItems: "center",
        gap: 14,
        padding: "12px 24px",
        borderRadius: 14,
        backgroundColor: "rgba(28, 8, 2, 0.62)",
        border: "1.5px solid rgba(250, 204, 21, 0.55)",
        boxShadow: "0 6px 24px rgba(0, 0, 0, 0.45)",
      }}
    >
      {/* Emblem Minimalis Piramida & Kompas Hidden Origin */}
      <svg width="36" height="36" viewBox="0 0 40 40">
        <circle
          cx="20"
          cy="20"
          r="17"
          fill="none"
          stroke={BRAND.gold}
          strokeWidth="2"
        />
        <polygon
          points="20,7 32,29 8,29"
          fill="none"
          stroke={BRAND.gold}
          strokeWidth="2.2"
          strokeLinejoin="round"
        />
        <circle cx="20" cy="22" r="3" fill={BRAND.gold} />
      </svg>

      <div style={{ display: "flex", flexDirection: "column", alignItems: "flex-start" }}>
        <div
          style={{
            fontFamily: BRAND.logoFont,
            fontSize: 28,
            fontWeight: 700,
            letterSpacing: 3,
            color: BRAND.cream,
            lineHeight: 1.05,
            textShadow: "0 2px 10px rgba(0, 0, 0, 0.7)",
          }}
        >
          HIDDEN ORIGIN
        </div>
      </div>
    </div>
  );
};
EOF

HAS_MIZZEL="false"
if [ -f "public/fonts/Mizzel.ttf" ]; then
  HAS_MIZZEL="true"
  echo ">>> Font lokal public/fonts/Mizzel.ttf ditemukan dan diaktifkan!"
else
  echo ">>> Info: public/fonts/Mizzel.ttf belum ada, memakai font Cinzel bergaya sejarah sebagai cadangan."
fi

cat << 'EOF' > src/Composition.tsx
import React from "react";
import {
  AbsoluteFill,
  Audio,
  Sequence,
  interpolate,
  spring,
  staticFile,
  useCurrentFrame,
  useVideoConfig,
} from "remotion";
import {
  BRAND,
  HiddenOriginBackground,
  HiddenOriginLogo,
  useHiddenOriginFonts,
} from "./brand";

const HAS_LOCAL_MIZZEL = __HAS_LOCAL_MIZZEL__;

const Scene1Hook: React.FC = () => {
  const frame = useCurrentFrame();
  const { fps } = useVideoConfig();

  const pop = spring({ frame, fps, config: { damping: 14, stiffness: 120 } });
  const subOpacity = interpolate(frame, [28, 46], [0, 1], {
    extrapolateLeft: "clamp",
    extrapolateRight: "clamp",
  });
  const fadeOut = interpolate(frame, [90, 105], [1, 0], {
    extrapolateLeft: "clamp",
    extrapolateRight: "clamp",
  });
  const zoom = interpolate(frame, [0, 105], [1, 1.07], {
    extrapolateRight: "clamp",
  });

  return (
    <AbsoluteFill
      style={{
        justifyContent: "center",
        alignItems: "center",
        padding: "0 86px",
        opacity: fadeOut,
        transform: `scale(${zoom})`,
      }}
    >
      <svg
        width="640"
        height="640"
        viewBox="0 0 400 400"
        style={{
          position: "absolute",
          opacity: 0.16,
          transform: `rotate(${frame * 0.45}deg)`,
        }}
      >
        <circle cx="200" cy="200" r="180" fill="none" stroke={BRAND.gold} strokeWidth="2" strokeDasharray="10 10" />
        <circle cx="200" cy="200" r="135" fill="none" stroke={BRAND.gold} strokeWidth="1.5" />
        <polygon points="200,15 212,65 188,65" fill={BRAND.gold} />
        <polygon points="200,385 212,335 188,335" fill={BRAND.gold} />
      </svg>

      {/* Teks Overlay: Montserrat */}
      <div
        style={{
          fontFamily: BRAND.overlayFont,
          fontWeight: 600,
          backgroundColor: "rgba(28, 8, 2, 0.55)",
          border: `2px solid ${BRAND.gold}`,
          color: BRAND.cream,
          padding: "12px 32px",
          borderRadius: 50,
          fontSize: 30,
          letterSpacing: 6,
          marginBottom: 42,
          transform: `scale(${pop})`,
        }}
      >
        ANCIENT MYSTERY
      </div>

      {/* Teks Judul: Montserrat ExtraBold (800) */}
      <div
        style={{
          fontFamily: BRAND.titleFont,
          fontWeight: BRAND.titleWeight,
          textAlign: "center",
          fontSize: 80,
          lineHeight: 1.1,
          color: BRAND.white,
          textTransform: "uppercase",
          transform: `translateY(${(1 - pop) * 50}px)`,
          textShadow: "0 8px 30px rgba(0,0,0,0.65)",
        }}
      >
        BUILT 6,000 YEARS{" "}
        <span style={{ color: BRAND.gold }}>BEFORE STONEHENGE</span>
      </div>

      {/* Teks Overlay: Montserrat */}
      <div
        style={{
          fontFamily: BRAND.overlayFont,
          fontWeight: BRAND.overlayWeight,
          marginTop: 44,
          fontSize: 40,
          color: BRAND.cream,
          textAlign: "center",
          lineHeight: 1.4,
          opacity: subOpacity,
        }}
      >
        And historians still can&apos;t explain how.
      </div>
    </AbsoluteFill>
  );
};

const Scene2Timeline: React.FC = () => {
  const frame = useCurrentFrame();
  const { fps } = useVideoConfig();

  const enter = spring({ frame, fps, config: { damping: 16 } });
  const yearVal = Math.round(
    interpolate(frame, [8, 62], [2500, 9600], {
      extrapolateLeft: "clamp",
      extrapolateRight: "clamp",
    })
  );
  const barWidth = interpolate(frame, [8, 62], [10, 100], {
    extrapolateLeft: "clamp",
    extrapolateRight: "clamp",
  });
  const fadeOut = interpolate(frame, [105, 120], [1, 0], {
    extrapolateLeft: "clamp",
    extrapolateRight: "clamp",
  });

  return (
    <AbsoluteFill
      style={{
        justifyContent: "center",
        alignItems: "center",
        padding: "0 86px",
        opacity: enter * fadeOut,
      }}
    >
      {/* Teks Overlay: Montserrat */}
      <div
        style={{
          fontFamily: BRAND.overlayFont,
          fontWeight: 600,
          fontSize: 34,
          letterSpacing: 5,
          color: BRAND.amber,
          marginBottom: 24,
        }}
      >
        GÖBEKLI TEPE • TURKEY
      </div>

      {/* Judul Angka Tahun: Montserrat ExtraBold */}
      <div
        style={{
          fontFamily: BRAND.titleFont,
          fontWeight: BRAND.titleWeight,
          fontSize: 126,
          color: BRAND.gold,
          fontVariantNumeric: "tabular-nums",
          textShadow: "0 8px 36px rgba(0, 0, 0, 0.55)",
        }}
      >
        {yearVal.toLocaleString("en-US")} BC
      </div>

      <div
        style={{
          width: "100%",
          height: 12,
          backgroundColor: "rgba(255,255,255,0.16)",
          borderRadius: 10,
          marginTop: 32,
          marginBottom: 48,
          overflow: "hidden",
        }}
      >
        <div
          style={{
            width: `${barWidth}%`,
            height: "100%",
            background: `linear-gradient(90deg, ${BRAND.amber}, ${BRAND.gold})`,
          }}
        />
      </div>

      {/* Teks Overlay: Montserrat */}
      <div
        style={{
          fontFamily: BRAND.overlayFont,
          fontWeight: 600,
          fontSize: 46,
          color: BRAND.white,
          textAlign: "center",
          lineHeight: 1.38,
        }}
      >
        Built <span style={{ color: BRAND.gold, fontWeight: 800 }}>11,600 years ago</span> — long
        before pottery, writing, or metal tools.
      </div>
    </AbsoluteFill>
  );
};

const Scene3Scan: React.FC = () => {
  const frame = useCurrentFrame();
  const { fps } = useVideoConfig();

  const rise = spring({ frame, fps, config: { damping: 15 } });
  const scanY = interpolate(frame, [10, 95], [20, 390], {
    extrapolateLeft: "clamp",
    extrapolateRight: "clamp",
  });
  const textFade = interpolate(frame, [35, 55], [0, 1], {
    extrapolateLeft: "clamp",
    extrapolateRight: "clamp",
  });
  const fadeOut = interpolate(frame, [105, 120], [1, 0], {
    extrapolateLeft: "clamp",
    extrapolateRight: "clamp",
  });

  return (
    <AbsoluteFill
      style={{
        justifyContent: "center",
        alignItems: "center",
        padding: "0 82px",
        opacity: fadeOut,
      }}
    >
      <div style={{ position: "relative", width: 520, height: 420, marginBottom: 40 }}>
        <svg width="520" height="420" viewBox="0 0 520 420">
          <g transform={`translate(0, ${(1 - rise) * 80})`}>
            <rect x="65" y="120" width="120" height="52" rx="6" fill="#2A1208" stroke={BRAND.gold} strokeWidth="3" />
            <rect x="98" y="172" width="54" height="220" rx="4" fill="#1A0903" stroke={BRAND.gold} strokeWidth="3" />

            <rect x="195" y="55" width="130" height="60" rx="6" fill="#2A1208" stroke={BRAND.cyan} strokeWidth="4" />
            <rect x="228" y="115" width="64" height="277" rx="4" fill="#1A0903" stroke={BRAND.cyan} strokeWidth="4" />

            <rect x="335" y="120" width="120" height="52" rx="6" fill="#2A1208" stroke={BRAND.gold} strokeWidth="3" />
            <rect x="368" y="172" width="54" height="220" rx="4" fill="#1A0903" stroke={BRAND.gold} strokeWidth="3" />
          </g>
          <line x1="20" y1={scanY} x2="500" y2={scanY} stroke={BRAND.cyan} strokeWidth="5" />
          <rect x="20" y={Math.max(0, scanY - 35)} width="480" height="35" fill="rgba(56, 189, 248, 0.16)" />
        </svg>
      </div>

      <div style={{ display: "flex", gap: 28, width: "100%", marginBottom: 48 }}>
        <div
          style={{
            flex: 1,
            backgroundColor: "rgba(28, 8, 2, 0.55)",
            border: `2px solid ${BRAND.cyan}`,
            borderRadius: 20,
            padding: "24px 16px",
            textAlign: "center",
          }}
        >
          <div
            style={{
              fontFamily: BRAND.titleFont,
              fontWeight: BRAND.titleWeight,
              fontSize: 52,
              color: BRAND.cyan,
            }}
          >
            20 TONS
          </div>
          <div
            style={{
              fontFamily: BRAND.overlayFont,
              fontWeight: BRAND.overlayWeight,
              fontSize: 24,
              color: BRAND.cream,
              letterSpacing: 2,
              marginTop: 6,
            }}
          >
            CARVED STONE
          </div>
        </div>
        <div
          style={{
            flex: 1,
            backgroundColor: "rgba(28, 8, 2, 0.55)",
            border: `2px solid ${BRAND.gold}`,
            borderRadius: 20,
            padding: "24px 16px",
            textAlign: "center",
          }}
        >
          <div
            style={{
              fontFamily: BRAND.titleFont,
              fontWeight: BRAND.titleWeight,
              fontSize: 52,
              color: BRAND.gold,
            }}
          >
            18 FEET
          </div>
          <div
            style={{
              fontFamily: BRAND.overlayFont,
              fontWeight: BRAND.overlayWeight,
              fontSize: 24,
              color: BRAND.cream,
              letterSpacing: 2,
              marginTop: 6,
            }}
          >
            MEGALITHS
          </div>
        </div>
      </div>

      {/* Judul Penekanan: Montserrat ExtraBold */}
      <div
        style={{
          fontFamily: BRAND.titleFont,
          fontWeight: BRAND.titleWeight,
          fontSize: 52,
          color: BRAND.white,
          textAlign: "center",
          lineHeight: 1.22,
          opacity: textFade,
          textShadow: "0 6px 24px rgba(0,0,0,0.6)",
        }}
      >
        THEN ITS BUILDERS{" "}
        <span style={{ color: BRAND.gold }}>DELIBERATELY BURIED IT.</span>
      </div>
    </AbsoluteFill>
  );
};

const Scene4Twist: React.FC = () => {
  const frame = useCurrentFrame();
  const { fps } = useVideoConfig();

  const pop = spring({ frame, fps, config: { damping: 14 } });
  const lineW = interpolate(frame, [10, 40], [0, 420], {
    extrapolateLeft: "clamp",
    extrapolateRight: "clamp",
  });
  const ctaOpacity = interpolate(frame, [42, 62], [0, 1], {
    extrapolateLeft: "clamp",
    extrapolateRight: "clamp",
  });

  return (
    <AbsoluteFill
      style={{
        justifyContent: "center",
        alignItems: "center",
        padding: "0 86px",
      }}
    >
      {/* Judul Utama: Montserrat ExtraBold */}
      <div
        style={{
          fontFamily: BRAND.titleFont,
          fontWeight: BRAND.titleWeight,
          fontSize: 104,
          color: BRAND.gold,
          textAlign: "center",
          lineHeight: 1.06,
          transform: `scale(${pop})`,
          textShadow: "0 8px 34px rgba(0, 0, 0, 0.55)",
        }}
      >
        95% IS STILL
      </div>
      <div
        style={{
          fontFamily: BRAND.titleFont,
          fontWeight: BRAND.titleWeight,
          fontSize: 78,
          color: BRAND.white,
          textAlign: "center",
          letterSpacing: 3,
          transform: `scale(${pop})`,
        }}
      >
        UNDERGROUND
      </div>

      <div
        style={{
          width: lineW,
          height: 6,
          backgroundColor: BRAND.gold,
          borderRadius: 4,
          margin: "44px 0",
        }}
      />

      {/* Teks Overlay: Montserrat */}
      <div
        style={{
          fontFamily: BRAND.overlayFont,
          fontWeight: BRAND.overlayWeight,
          fontSize: 46,
          color: BRAND.cream,
          textAlign: "center",
          lineHeight: 1.38,
        }}
      >
        What were they trying to hide?
      </div>

      <div
        style={{
          fontFamily: BRAND.titleFont,
          fontWeight: BRAND.titleWeight,
          marginTop: 72,
          padding: "20px 44px",
          borderRadius: 60,
          backgroundColor: BRAND.gold,
          color: "#1C0802",
          fontSize: 32,
          letterSpacing: 3,
          opacity: ctaOpacity,
          boxShadow: "0 10px 30px rgba(0, 0, 0, 0.45)",
        }}
      >
        FOLLOW FOR PART 2
      </div>
    </AbsoluteFill>
  );
};

export const MyComposition: React.FC = () => {
  useHiddenOriginFonts(HAS_LOCAL_MIZZEL);
  const frame = useCurrentFrame();
  const { durationInFrames } = useVideoConfig();
  const progress = (frame / durationInFrames) * 100;

  return (
    <AbsoluteFill>
      {/* Latar Belakang Oranye Tua + Partikel Khas Hidden Origin */}
      <HiddenOriginBackground />

      {/* Layer Audio: BGM + SFX + 4 Narasi Voiceover Tersinkron */}
      <Audio src={staticFile("bgm.wav")} volume={0.26} />
      <Audio src={staticFile("sfx.wav")} volume={0.62} />
      <Sequence from={0}>
        <Audio src={staticFile("vo1.mp3")} volume={1.0} />
      </Sequence>
      <Sequence from={105}>
        <Audio src={staticFile("vo2.mp3")} volume={1.0} />
      </Sequence>
      <Sequence from={225}>
        <Audio src={staticFile("vo3.mp3")} volume={1.0} />
      </Sequence>
      <Sequence from={345}>
        <Audio src={staticFile("vo4.mp3")} volume={1.0} />
      </Sequence>

      <Sequence from={0} durationInFrames={105}>
        <Scene1Hook />
      </Sequence>
      <Sequence from={105} durationInFrames={120}>
        <Scene2Timeline />
      </Sequence>
      <Sequence from={225} durationInFrames={120}>
        <Scene3Scan />
      </Sequence>
      <Sequence from={345} durationInFrames={105}>
        <Scene4Twist />
      </Sequence>

      {/* Progress Bar Atas */}
      <div
        style={{
          position: "absolute",
          top: 76,
          left: 64,
          right: 64,
          height: 8,
          backgroundColor: "rgba(255,255,255,0.16)",
          borderRadius: 8,
          overflow: "hidden",
        }}
      >
        <div
          style={{
            width: `${progress}%`,
            height: "100%",
            backgroundColor: BRAND.gold,
          }}
        />
      </div>

      {/* Logo Hidden Origin Pojok Kanan Atas (Font Mizzel) */}
      <HiddenOriginLogo />
    </AbsoluteFill>
  );
};
EOF

sed -i "s/__HAS_LOCAL_MIZZEL__/$HAS_MIZZEL/g" src/Composition.tsx

echo ">>> 5/5 Render video ber-branding Hidden Origin + Audio ke out/hidden-origin-test.mp4 ..."
npx remotion render MyComp out/hidden-origin-test.mp4
echo ">>> SELESAI! Buka folder my-video/out lalu download hidden-origin-test.mp4"
