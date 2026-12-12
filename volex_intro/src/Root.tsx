import { Composition } from "remotion";
import { VolexIntro, INTRO_DURATION, INTRO_FPS } from "./VolexIntro";

export const RemotionRoot: React.FC = () => (
  <Composition
    id="VolexIntro"
    component={VolexIntro}
    durationInFrames={INTRO_DURATION}
    fps={INTRO_FPS}
    width={1080}
    height={1920}
  />
);
