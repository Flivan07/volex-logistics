import React from "react";
import {
  AbsoluteFill,
  Easing,
  Img,
  interpolate,
  spring,
  staticFile,
  useCurrentFrame,
  useVideoConfig,
} from "remotion";
import { Truck, TRUCK_WIDTH, WHEEL_RADIUS } from "./Truck";

export const INTRO_FPS = 30;
export const INTRO_DURATION = 150; // 5 seconds

const RED = "#E11D2A";
const INK = "#0B0C0F";

// Layout (1080 x 1920 portrait)
const HORIZON_Y = 1120;
const ROAD_TOP = 1180;
const ROAD_BOTTOM = 1520;
const TRUCK_BOTTOM = 1430; // where the tyres touch the road
// Truck drawn at 78% so it stays fully visible on narrow phones (cover crop).
const S = 0.78;
const TW = TRUCK_WIDTH * S;

/** Horizontal position of the truck's left edge for a frame. */
const truckX = (frame: number, fps: number, width: number): number => {
  const parked = (width - TW) / 2;
  const start = -TW - 80;
  // 1) Drive in and brake gently in the middle.
  const arrive = spring({
    frame: frame - 4,
    fps,
    config: { damping: 200, mass: 1.2 },
    durationInFrames: 46,
  });
  // 2) Pull away to the right, speeding up.
  const leave = interpolate(frame, [78, 118], [0, 1], {
    extrapolateLeft: "clamp",
    extrapolateRight: "clamp",
    easing: Easing.in(Easing.cubic),
  });
  return start + (parked - start) * arrive + (width + 120 - parked) * leave;
};

export const VolexIntro: React.FC = () => {
  const frame = useCurrentFrame();
  const { fps, width } = useVideoConfig();

  const x = truckX(frame, fps, width);
  const speed = Math.abs(x - truckX(frame - 1, fps, width));
  const wheelAngle = (x / (WHEEL_RADIUS * S)) * (180 / Math.PI);
  // Tiny suspension bounce while the engine idles.
  const idle = speed < 1 ? Math.sin(frame * 0.9) * 1.6 : Math.sin(frame * 2.1) * 0.8;

  // Tagline in, then out when the truck leaves.
  const tagIn = spring({ frame: frame - 26, fps, config: { damping: 200 } });
  const tagOut = interpolate(frame, [84, 100], [1, 0], {
    extrapolateLeft: "clamp",
    extrapolateRight: "clamp",
  });

  // Hand-over to the login page: the scene fades to white and the VOLEX
  // wordmark settles in the centre.
  const white = interpolate(frame, [104, 126], [0, 1], {
    extrapolateLeft: "clamp",
    extrapolateRight: "clamp",
    easing: Easing.inOut(Easing.quad),
  });
  // No overshoot: by the last frame the logo sits still, exactly centred and
  // 640px wide, so the app can take it over and glide it into the login page.
  const logoIn = spring({ frame: frame - 112, fps, config: { damping: 200 }, durationInFrames: 30 });

  const cloudShift = frame * 0.6;

  return (
    <AbsoluteFill style={{ fontFamily: "Inter, Helvetica, Arial, sans-serif" }}>
      {/* Sky */}
      <AbsoluteFill
        style={{
          background:
            "linear-gradient(180deg, #A9CBEA 0%, #CFE2F3 45%, #EEF4FA 58%, #F6EBDD 64%)",
        }}
      />

      {/* Clouds */}
      <Cloud x={120 - cloudShift} y={300} scale={1.2} />
      <Cloud x={680 - cloudShift * 0.7} y={180} scale={0.9} />
      <Cloud x={900 - cloudShift * 1.1} y={560} scale={0.7} />
      <Cloud x={-80 - cloudShift * 0.5} y={720} scale={0.8} />

      {/* Hajar-style mountains on the horizon */}
      <svg
        width={1080}
        height={1920}
        style={{ position: "absolute", inset: 0 }}
        viewBox="0 0 1080 1920"
      >
        <path
          d={`M0 ${HORIZON_Y} L0 960 L120 900 L210 960 L330 860 L460 950 L560 880 L700 980 L820 890 L950 960 L1080 900 L1080 ${HORIZON_Y} Z`}
          fill="#B7C2CF"
        />
        <path
          d={`M0 ${HORIZON_Y} L0 1030 L150 990 L300 1060 L420 1000 L600 1070 L760 1010 L900 1060 L1080 1010 L1080 ${HORIZON_Y} Z`}
          fill="#9AA6B4"
        />
        {/* Desert ground */}
        <rect x={0} y={HORIZON_Y} width={1080} height={1920 - HORIZON_Y} fill="#E9D8BF" />
        <rect x={0} y={ROAD_BOTTOM} width={1080} height={1920 - ROAD_BOTTOM} fill="#E2CCAD" />
        {/* Road */}
        <rect x={0} y={ROAD_TOP} width={1080} height={ROAD_BOTTOM - ROAD_TOP} fill="#2B2F36" />
        <rect x={0} y={ROAD_TOP} width={1080} height={10} fill="#3A3F47" />
        <rect x={0} y={ROAD_BOTTOM - 10} width={1080} height={10} fill="#3A3F47" />
        {Array.from({ length: 9 }).map((_, i) => (
          <rect
            key={i}
            x={i * 140 - 20}
            y={(ROAD_TOP + ROAD_BOTTOM) / 2 + 40}
            width={80}
            height={10}
            rx={5}
            fill="#F4F4F5"
            opacity={0.85}
          />
        ))}
      </svg>

      {/* Tagline */}
      <div
        style={{
          position: "absolute",
          top: 430,
          width: "100%",
          textAlign: "center",
          opacity: tagIn * tagOut,
          transform: `translateY(${(1 - tagIn) * 30}px)`,
        }}
      >
        <div style={{ fontSize: 78, fontWeight: 900, color: INK, letterSpacing: -1, lineHeight: 1.05 }}>
          Every move
          <br />
          is <span style={{ color: RED }}>planned.</span>
        </div>
        <div style={{ marginTop: 24, fontSize: 34, fontWeight: 600, color: "#3F4650" }}>
          Freight from Oman to the world
        </div>
      </div>

      {/* Dust kicked up behind the truck while it moves */}
      {speed > 2 &&
        [0, 1, 2, 3].map((i) => {
          const age = (frame + i * 4) % 16;
          return (
            <div
              key={i}
              style={{
                position: "absolute",
                left: x - 30 - age * 6,
                top: TRUCK_BOTTOM - 40 - age * 3,
                width: 40 + age * 4,
                height: 40 + age * 4,
                borderRadius: "50%",
                background: "#D9C4A3",
                opacity: Math.min(0.55, speed / 40) * (1 - age / 16),
              }}
            />
          );
        })}

      {/* Truck shadow + truck */}
      <div
        style={{
          position: "absolute",
          left: x + 30,
          top: TRUCK_BOTTOM - 14,
          width: TW - 30,
          height: 30,
          borderRadius: "50%",
          background: "rgba(0,0,0,0.28)",
          filter: "blur(8px)",
        }}
      />
      <div
        style={{
          position: "absolute",
          left: x,
          top: TRUCK_BOTTOM - 420 * S + idle,
          transform: `scale(${S})`,
          transformOrigin: "left top",
        }}
      >
        <Truck wheelAngle={wheelAngle} frame={frame} moving={speed > 1} />
      </div>

      {/* Fade to the login page */}
      <AbsoluteFill style={{ backgroundColor: "white", opacity: white }} />
      <AbsoluteFill
        style={{
          alignItems: "center",
          justifyContent: "center",
          opacity: Math.min(1, logoIn),
        }}
      >
        <Img
          src={staticFile("logo_wordmark.png")}
          style={{
            width: 640,
            transform: `scale(${0.85 + 0.15 * logoIn})`,
          }}
        />
      </AbsoluteFill>
    </AbsoluteFill>
  );
};

const Cloud: React.FC<{ x: number; y: number; scale: number }> = ({ x, y, scale }) => (
  <div
    style={{
      position: "absolute",
      left: x,
      top: y,
      transform: `scale(${scale})`,
      transformOrigin: "left top",
      opacity: 0.9,
    }}
  >
    <svg width={340} height={130} viewBox="0 0 340 130">
      <g fill="white">
        <ellipse cx={90} cy={85} rx={80} ry={40} />
        <ellipse cx={170} cy={60} rx={80} ry={55} />
        <ellipse cx={250} cy={85} rx={80} ry={40} />
        <rect x={60} y={85} width={220} height={40} rx={20} />
      </g>
    </svg>
  </div>
);
