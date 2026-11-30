#!/usr/bin/env bash
set -e

cd /workspaces/Remotion-Video-/my-video
mkdir -p public/fonts src out

echo ">>> 1/4 Memeriksa mesin suara narasi Inggris (edge-tts)..."
python3 -c "import edge_tts" 2>/dev/null || python3 -m pip install --break-system-packages -q edge-tts || python3 -m pip install -q edge-tts

echo ">>> 2/4 Membuat suara narator pria US deep (gaya Adam: en-US-SteffanNeural, pitch -8Hz)..."
VOICE="en-US-SteffanNeural"
PITCH="-8Hz"

python3 -m edge_tts --voice "$VOICE" --rate=+15% --pitch="$PITCH" \
  --text "Built six thousand years before Stonehenge, and historians still can't explain how." \
  --write-media public/vo1.mp3

python3 -m edge_tts --voice "$VOICE" --rate=+15% --pitch="$PITCH" \
  --text "Gobekli Tepe dates to ninety-six hundred BC, before writing or metal tools." \
  --write-media public/vo2.mp3

python3 -m edge_tts --voice "$VOICE" --rate=+15% --pitch="$PITCH" \
  --text "Its builders carved twenty-ton pillars, then deliberately buried the entire site." \
  --write-media public/vo3.mp3

python3 -m edge_tts --voice "$VOICE" --rate=+16% --pitch="$PITCH" \
  --text "Ninety-five percent is still buried. What did they hide? Follow for Part 2." \
  --write-media public/vo4.mp3

echo ">>> 3/4 Memperhalus Sound FX (volume 18%) & BGM (volume 18%)..."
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

# 1. Dark Mystery Ambient Drone BGM (15s) - hangat, rendah, tidak mengganggu vokal
bgm = [0.0] * N
for i in range(N):
    t = i / SR
    env = min(1.0, t / 0.8) * min(1.0, (DUR - t) / 1.2)
    lfo = 0.78 + 0.22 * math.sin(2 * math.pi * 0.2 * t)
    val = (
        0.38 * math.sin(2 * math.pi * 55.0 * t) +
        0.24 * math.sin(2 * math.pi * 110.0 * t + 0.4 * math.sin(2 * math.pi * 0.14 * t)) +
        0.12 * math.sin(2 * math.pi * 130.81 * t)
    )
    bgm[i] = val * env * lfo * 0.42

write_wav("public/bgm.wav", bgm)

# 2. Synchronized Cinematic SFX Track (15s) - lebih halus & dalam, disesuaikan timing scene baru
sfx = [0.0] * N
rng = random.Random(42)

def add_boom(start_s, dur_s=1.3, amp=0.75, f_start=105.0, f_end=28.0):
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
        env = min(1.0, k / (0.015 * SR)) * math.exp(-3.4 * u)
        sfx[idx] += math.sin(phase) * env * amp

def add_whoosh(start_s, dur_s=0.55, amp=0.40):
    idx0 = int(start_s * SR)
    length = int(dur_s * SR)
    lp = 0.0
    for k in range(length):
        idx = idx0 + k
        if idx >= N:
            break
        u = k / length
        env = math.sin(math.pi * u) ** 1.6
        alpha = 0.025 + 0.16 * math.sin(math.pi * u)
        noise = rng.uniform(-1.0, 1.0)
        lp = lp + alpha * (noise - lp)
        sfx[idx] += lp * env * amp * 2.0

def add_tick(start_s, amp=0.28, freq=950.0):
    idx0 = int(start_s * SR)
    length = int(0.03 * SR)
    for k in range(length):
        idx = idx0 + k
        if idx >= N:
            break
        u = k / length
        env = math.exp(-14.0 * u)
        sfx[idx] += math.sin(2 * math.pi * freq * (k / SR)) * env * amp

def add_scan(start_s, dur_s=2.4, amp=0.25):
    idx0 = int(start_s * SR)
    length = int(dur_s * SR)
    phase = 0.0
    for k in range(length):
        idx = idx0 + k
        if idx >= N:
            break
        u = k / length
        env = math.sin(math.pi * u) ** 0.8
        # Frekuensi rendah-menengah agar halus dan tidak melengking
        freq = 180.0 + 110.0 * u + 12.0 * math.sin(2 * math.pi * 5.0 * (k / SR))
        phase += 2 * math.pi * freq / SR
        sfx[idx] += (0.75 * math.sin(phase) + 0.25 * math.sin(2 * phase)) * env * amp

def add_riser(start_s, dur_s=1.5, amp=0.42):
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
        freq = 80.0 + 260.0 * (u ** 2.0)
        phase += 2 * math.pi * freq / SR
        noise = rng.uniform(-1.0, 1.0)
        lp = lp + (0.03 + 0.2 * u) * (noise - lp)
        sfx[idx] += (0.65 * math.sin(phase) + 0.55 * lp) * env * amp

# Scene 1 (0.0s - 3.6s)
add_boom(0.02, dur_s=1.4, amp=0.75)
add_whoosh(0.0, dur_s=0.45, amp=0.30)

# Scene 2 (3.6s - 7.5s): Whoosh + soft ticking saat angka naik
add_whoosh(3.45, dur_s=0.5, amp=0.38)
t_tick = 3.85
step = 0
while t_tick <= 5.65:
    add_tick(t_tick, amp=0.25, freq=880.0 + step * 25.0)
    t_tick += 0.10
    step += 1
add_boom(5.70, dur_s=0.65, amp=0.38, f_start=90.0, f_end=38.0)

# Scene 3 (7.5s - 11.2s): Whoosh + low laser scan + subtle riser
add_whoosh(7.35, dur_s=0.5, amp=0.38)
add_scan(7.70, dur_s=2.3, amp=0.25)
add_riser(9.65, dur_s=1.5, amp=0.42)

# Scene 4 (11.2s - 15.0s): Final boom + soft CTA pop
add_boom(11.2, dur_s=1.6, amp=0.80, f_start=110.0, f_end=26.0)
add_tick(12.6, amp=0.30, freq=740.0)

write_wav("public/sfx.wav", sfx)
PYEOF
python3 make_audio.py

HAS_MIZZEL="false"
if [ -f "public/fonts/Mizzel.ttf" ]; then
  HAS_MIZZEL="true"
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
  const subOpacity = interpolate(frame, [26, 44], [0, 1], {
    extrapolateLeft: "clamp",
    extrapolateRight: "clamp",
  });
  const fadeOut = interpolate(frame, [94, 108], [1, 0], {
    extrapolateLeft: "clamp",
    extrapolateRight: "clamp",
  });
  const zoom = interpolate(frame, [0, 108], [1, 1.07], {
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
    interpolate(frame, [8, 60], [2500, 9600], {
      extrapolateLeft: "clamp",
      extrapolateRight: "clamp",
    })
  );
  const barWidth = interpolate(frame, [8, 60], [10, 100], {
    extrapolateLeft: "clamp",
    extrapolateRight: "clamp",
  });
  const fadeOut = interpolate(frame, [103, 117], [1, 0], {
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
  const scanY = interpolate(frame, [8, 88], [20, 390], {
    extrapolateLeft: "clamp",
    extrapolateRight: "clamp",
  });
  const textFade = interpolate(frame, [30, 50], [0, 1], {
    extrapolateLeft: "clamp",
    extrapolateRight: "clamp",
  });
  const fadeOut = interpolate(frame, [97, 111], [1, 0], {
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
  const lineW = interpolate(frame, [10, 38], [0, 420], {
    extrapolateLeft: "clamp",
    extrapolateRight: "clamp",
  });
  const ctaOpacity = interpolate(frame, [40, 58], [0, 1], {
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
      <HiddenOriginBackground />

      {/* Audio Balancing: SFX 18% (15-20%), BGM 18%, Narator 100% tanpa tumpang tindih */}
      <Audio src={staticFile("bgm.wav")} volume={0.18} />
      <Audio src={staticFile("sfx.wav")} volume={0.18} />

      <Sequence from={0} durationInFrames={108}>
        <Audio src={staticFile("vo1.mp3")} volume={1.0} />
      </Sequence>
      <Sequence from={108} durationInFrames={117}>
        <Audio src={staticFile("vo2.mp3")} volume={1.0} />
      </Sequence>
      <Sequence from={225} durationInFrames={111}>
        <Audio src={staticFile("vo3.mp3")} volume={1.0} />
      </Sequence>
      <Sequence from={336} durationInFrames={114}>
        <Audio src={staticFile("vo4.mp3")} volume={1.0} />
      </Sequence>

      <Sequence from={0} durationInFrames={108}>
        <Scene1Hook />
      </Sequence>
      <Sequence from={108} durationInFrames={117}>
        <Scene2Timeline />
      </Sequence>
      <Sequence from={225} durationInFrames={111}>
        <Scene3Scan />
      </Sequence>
      <Sequence from={336} durationInFrames={114}>
        <Scene4Twist />
      </Sequence>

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

      <HiddenOriginLogo />
    </AbsoluteFill>
  );
};
EOF

sed -i "s/__HAS_LOCAL_MIZZEL__/$HAS_MIZZEL/g" src/Composition.tsx

echo ">>> 4/4 Render ulang ke out/hidden-origin-v2.mp4 ..."
npx remotion render MyComp out/hidden-origin-v2.mp4
echo ">>> SELESAI! Buka folder my-video/out lalu download hidden-origin-v2.mp4"
