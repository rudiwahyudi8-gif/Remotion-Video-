#!/usr/bin/env bash
set -e

cd /workspaces/Remotion-Video-/my-video
mkdir -p src out

echo ">>> Menulis src/Root.tsx (Format 9:16, 15 detik, 30fps)..."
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

echo ">>> Menulis src/Composition.tsx (Animasi Misteri Gobekli Tepe)..."
cat << 'EOF' > src/Composition.tsx
import React from "react";
import {
  AbsoluteFill,
  Sequence,
  interpolate,
  spring,
  useCurrentFrame,
  useVideoConfig,
} from "remotion";

const GOLD = "#FACC15";
const AMBER = "#D97706";
const CYAN = "#38BDF8";

const DustParticles: React.FC = () => {
  const frame = useCurrentFrame();
  const dots = Array.from({ length: 18 }, (_, i) => {
    const x = ((i * 73 + 17) % 92) + 4;
    const baseY = (i * 59 + 11) % 100;
    const y = (baseY - frame * (0.08 + (i % 4) * 0.03) + 100) % 100;
    const size = 4 + (i % 4) * 3;
    const opacity = 0.15 + ((Math.sin(frame * 0.06 + i) + 1) / 2) * 0.35;
    return { x, y, size, opacity };
  });

  return (
    <AbsoluteFill style={{ pointerEvents: "none" }}>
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
            backgroundColor: GOLD,
            opacity: d.opacity,
            boxShadow: `0 0 12px ${GOLD}`,
          }}
        />
      ))}
    </AbsoluteFill>
  );
};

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
        padding: "0 90px",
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
          opacity: 0.18,
          transform: `rotate(${frame * 0.45}deg)`,
        }}
      >
        <circle cx="200" cy="200" r="180" fill="none" stroke={GOLD} strokeWidth="2" strokeDasharray="10 10" />
        <circle cx="200" cy="200" r="135" fill="none" stroke={GOLD} strokeWidth="1.5" />
        <polygon points="200,15 212,65 188,65" fill={GOLD} />
        <polygon points="200,385 212,335 188,335" fill={GOLD} />
      </svg>

      <div
        style={{
          backgroundColor: "rgba(220, 38, 38, 0.25)",
          border: "2px solid #EF4444",
          color: "#FCA5A5",
          padding: "12px 32px",
          borderRadius: 50,
          fontSize: 32,
          fontWeight: 800,
          letterSpacing: 6,
          marginBottom: 44,
          transform: `scale(${pop})`,
        }}
      >
        ANCIENT MYSTERY
      </div>

      <div
        style={{
          textAlign: "center",
          fontSize: 84,
          fontWeight: 900,
          lineHeight: 1.08,
          color: "#FFFFFF",
          textTransform: "uppercase",
          transform: `translateY(${(1 - pop) * 50}px)`,
          textShadow: "0 8px 30px rgba(0,0,0,0.8)",
        }}
      >
        BUILT 6,000 YEARS{" "}
        <span style={{ color: GOLD }}>BEFORE STONEHENGE</span>
      </div>

      <div
        style={{
          marginTop: 44,
          fontSize: 40,
          color: "#D1D5DB",
          textAlign: "center",
          lineHeight: 1.35,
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
        padding: "0 90px",
        opacity: enter * fadeOut,
      }}
    >
      <div
        style={{
          fontSize: 34,
          fontWeight: 700,
          letterSpacing: 5,
          color: AMBER,
          marginBottom: 24,
        }}
      >
        GÖBEKLI TEPE • TURKEY
      </div>

      <div
        style={{
          fontSize: 132,
          fontWeight: 900,
          color: GOLD,
          fontVariantNumeric: "tabular-nums",
          textShadow: "0 0 40px rgba(250, 204, 21, 0.45)",
        }}
      >
        {yearVal.toLocaleString("en-US")} BC
      </div>

      <div
        style={{
          width: "100%",
          height: 12,
          backgroundColor: "rgba(255,255,255,0.12)",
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
            background: `linear-gradient(90deg, ${AMBER}, ${GOLD})`,
          }}
        />
      </div>

      <div
        style={{
          fontSize: 48,
          fontWeight: 700,
          color: "#FFFFFF",
          textAlign: "center",
          lineHeight: 1.35,
        }}
      >
        Built <span style={{ color: GOLD }}>11,600 years ago</span> — long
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
        padding: "0 85px",
        opacity: fadeOut,
      }}
    >
      <div style={{ position: "relative", width: 520, height: 420, marginBottom: 40 }}>
        <svg width="520" height="420" viewBox="0 0 520 420">
          <g transform={`translate(0, ${(1 - rise) * 80})`}>
            <rect x="65" y="120" width="120" height="52" rx="6" fill="#27272A" stroke={GOLD} strokeWidth="3" />
            <rect x="98" y="172" width="54" height="220" rx="4" fill="#18181B" stroke={GOLD} strokeWidth="3" />

            <rect x="195" y="55" width="130" height="60" rx="6" fill="#27272A" stroke={CYAN} strokeWidth="4" />
            <rect x="228" y="115" width="64" height="277" rx="4" fill="#18181B" stroke={CYAN} strokeWidth="4" />

            <rect x="335" y="120" width="120" height="52" rx="6" fill="#27272A" stroke={GOLD} strokeWidth="3" />
            <rect x="368" y="172" width="54" height="220" rx="4" fill="#18181B" stroke={GOLD} strokeWidth="3" />
          </g>
          <line x1="20" y1={scanY} x2="500" y2={scanY} stroke={CYAN} strokeWidth="5" />
          <rect x="20" y={Math.max(0, scanY - 35)} width="480" height="35" fill="rgba(56, 189, 248, 0.16)" />
        </svg>
      </div>

      <div style={{ display: "flex", gap: 28, width: "100%", marginBottom: 48 }}>
        <div
          style={{
            flex: 1,
            backgroundColor: "rgba(255,255,255,0.06)",
            border: `2px solid ${CYAN}`,
            borderRadius: 20,
            padding: "24px 16px",
            textAlign: "center",
          }}
        >
          <div style={{ fontSize: 56, fontWeight: 900, color: CYAN }}>20 TONS</div>
          <div style={{ fontSize: 26, color: "#D1D5DB", letterSpacing: 2 }}>CARVED STONE</div>
        </div>
        <div
          style={{
            flex: 1,
            backgroundColor: "rgba(255,255,255,0.06)",
            border: `2px solid ${GOLD}`,
            borderRadius: 20,
            padding: "24px 16px",
            textAlign: "center",
          }}
        >
          <div style={{ fontSize: 56, fontWeight: 900, color: GOLD }}>18 FEET</div>
          <div style={{ fontSize: 26, color: "#D1D5DB", letterSpacing: 2 }}>MEGALITHS</div>
        </div>
      </div>

      <div
        style={{
          fontSize: 54,
          fontWeight: 900,
          color: "#FFFFFF",
          textAlign: "center",
          lineHeight: 1.2,
          opacity: textFade,
        }}
      >
        THEN ITS BUILDERS{" "}
        <span style={{ color: GOLD }}>DELIBERATELY BURIED IT.</span>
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
        padding: "0 90px",
      }}
    >
      <div
        style={{
          fontSize: 112,
          fontWeight: 900,
          color: GOLD,
          textAlign: "center",
          lineHeight: 1.05,
          transform: `scale(${pop})`,
          textShadow: "0 0 50px rgba(250, 204, 21, 0.35)",
        }}
      >
        95% IS STILL
      </div>
      <div
        style={{
          fontSize: 82,
          fontWeight: 900,
          color: "#FFFFFF",
          textAlign: "center",
          letterSpacing: 4,
          transform: `scale(${pop})`,
        }}
      >
        UNDERGROUND
      </div>

      <div
        style={{
          width: lineW,
          height: 6,
          backgroundColor: GOLD,
          borderRadius: 4,
          margin: "44px 0",
        }}
      />

      <div
        style={{
          fontSize: 48,
          fontWeight: 600,
          color: "#E5E7EB",
          textAlign: "center",
          lineHeight: 1.35,
        }}
      >
        What were they trying to hide?
      </div>

      <div
        style={{
          marginTop: 72,
          padding: "20px 44px",
          borderRadius: 60,
          backgroundColor: GOLD,
          color: "#09090B",
          fontSize: 34,
          fontWeight: 900,
          letterSpacing: 3,
          opacity: ctaOpacity,
        }}
      >
        FOLLOW FOR PART 2
      </div>
    </AbsoluteFill>
  );
};

export const MyComposition: React.FC = () => {
  const frame = useCurrentFrame();
  const { durationInFrames } = useVideoConfig();
  const progress = (frame / durationInFrames) * 100;

  return (
    <AbsoluteFill
      style={{
        background: "radial-gradient(circle at 50% 35%, #1E1B16 0%, #09090B 75%)",
        fontFamily: "system-ui, -apple-system, 'Segoe UI', Roboto, sans-serif",
      }}
    >
      <DustParticles />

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

      <div
        style={{
          position: "absolute",
          top: 90,
          left: 80,
          right: 80,
          height: 8,
          backgroundColor: "rgba(255,255,255,0.12)",
          borderRadius: 8,
          overflow: "hidden",
        }}
      >
        <div
          style={{
            width: `${progress}%`,
            height: "100%",
            backgroundColor: GOLD,
          }}
        />
      </div>
    </AbsoluteFill>
  );
};
EOF

echo ">>> Mulai render video ke out/ancient-mystery.mp4 ..."
npx remotion render MyComp out/ancient-mystery.mp4
echo ">>> SELESAI! Buka folder my-video/out lalu download ancient-mystery.mp4"
