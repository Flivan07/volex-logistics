import React from "react";
import { Img, staticFile } from "remotion";

export const TRUCK_WIDTH = 900;
export const WHEEL_RADIUS = 46;
const HEIGHT = 420;

const RED = "#E11D2A";
const INK = "#0B0C0F";

/** A Volex box truck facing right, drawn in SVG. The trailer carries the
 * official VOLEX wordmark. */
export const Truck: React.FC<{ wheelAngle: number; frame: number; moving: boolean }> = ({
  wheelAngle,
  frame,
  moving,
}) => {
  const wheelY = HEIGHT - WHEEL_RADIUS;
  const wheels = [120, 230, 735];
  // Exhaust puffs from the stack behind the cab.
  const puffs = [0, 1, 2].map((i) => {
    const t = ((frame + i * 7) % 21) / 21;
    return { t, i };
  });

  return (
    <div style={{ position: "relative", width: TRUCK_WIDTH, height: HEIGHT }}>
      <svg width={TRUCK_WIDTH} height={HEIGHT} viewBox={`0 0 ${TRUCK_WIDTH} ${HEIGHT}`}>
        {/* exhaust */}
        {puffs.map(({ t, i }) => (
          <circle
            key={i}
            cx={612 - t * (moving ? 120 : 30)}
            cy={70 - t * 60}
            r={10 + t * 22}
            fill="#9CA3AF"
            opacity={(1 - t) * 0.45}
          />
        ))}
        <rect x={604} y={70} width={14} height={80} rx={4} fill="#4B5563" />

        {/* Trailer box */}
        <rect x={10} y={40} width={590} height={300} rx={14} fill="#FFFFFF" stroke="#D1D5DB" strokeWidth={4} />
        <rect x={10} y={300} width={590} height={22} fill={RED} />
        <rect x={10} y={322} width={590} height={8} fill={INK} />
        {/* trailer ribs */}
        {[150, 300, 450].map((rx) => (
          <rect key={rx} x={rx} y={44} width={3} height={256} fill="#EEF0F3" />
        ))}

        {/* Chassis */}
        <rect x={0} y={332} width={880} height={30} rx={6} fill="#1F2937" />

        {/* Cab */}
        <path
          d="M622 130 L790 130 Q812 130 824 150 L872 236 Q880 250 880 268 L880 340 L622 340 Z"
          fill={INK}
        />
        {/* window */}
        <path d="M700 150 L782 150 Q794 150 800 160 L838 232 L700 232 Z" fill="#9CC7EA" />
        <path d="M712 158 L740 158 L716 224 L712 224 Z" fill="white" opacity={0.5} />
        {/* door line + handle */}
        <rect x={690} y={150} width={4} height={185} fill="#1F2937" />
        <rect x={706} y={252} width={30} height={7} rx={3} fill="#4B5563" />
        {/* red stripe on the cab */}
        <rect x={622} y={290} width={258} height={18} fill={RED} />
        {/* headlight + bumper */}
        <rect x={862} y={258} width={18} height={22} rx={4} fill="#FDE68A" />
        <rect x={840} y={330} width={50} height={22} rx={6} fill="#374151" />
        {/* mirror */}
        <rect x={846} y={168} width={8} height={40} rx={3} fill="#1F2937" />

        {/* Wheels */}
        {wheels.map((cx) => (
          <g key={cx} transform={`translate(${cx} ${wheelY})`}>
            <circle r={WHEEL_RADIUS} fill="#111" />
            <circle r={WHEEL_RADIUS - 12} fill="#6B7280" />
            <g transform={`rotate(${wheelAngle})`}>
              {[0, 60, 120].map((a) => (
                <rect
                  key={a}
                  x={-3}
                  y={-(WHEEL_RADIUS - 14)}
                  width={6}
                  height={(WHEEL_RADIUS - 14) * 2}
                  fill="#D1D5DB"
                  transform={`rotate(${a})`}
                />
              ))}
            </g>
            <circle r={9} fill="#E5E7EB" />
          </g>
        ))}
      </svg>

      {/* Official wordmark on the trailer */}
      <Img
        src={staticFile("logo_wordmark.png")}
        style={{ position: "absolute", left: 60, top: 108, width: 490 }}
      />
    </div>
  );
};
