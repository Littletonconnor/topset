// The drawings and scenes in public/pictures/, named by the exercise they show.
export interface Drawing {
  readonly src: string;
  readonly width: number;
  readonly height: number;
}

/** A lift, as the app draws it. */
export const drawingOf = (id: string): Drawing => ({ src: `/pictures/lifts/${id}.svg`, width: 100, height: 100 });

/** The lift outdoors by day, as on the app's program cards. */
export const sceneOf = (id: string): Drawing => ({ src: `/pictures/scenes/${id}.webp`, width: 780, height: 472 });

/** A program's own lift at the time of day that is its own, for its place on a shelf. */
export const posterOf = (program: string): Drawing => ({
  src: `/pictures/posters/${program}.webp`,
  width: 579,
  height: 840,
});

/** The same as a scene, drawn wide with room for words before it. */
export const wideSceneOf = (id: string): Drawing => ({ src: `/pictures/wide/${id}.webp`, width: 740, height: 264 });

/** One point of the rep: `step` counts the guide's cues from 1. */
export const stepOf = (id: string, step: number): Drawing => ({
  src: `/pictures/how/${id}-${step}.webp`,
  width: 590,
  height: 500,
});

/** The lift outdoors, drawn to one side of the calculator's answer. */
export const panelOf = (id: string): Drawing => ({ src: `/pictures/panel/${id}.webp`, width: 1440, height: 960 });

/** A lift alone against the light by day, to stand on a picture's ground. */
export const standingOf = (id: string): Drawing => ({ src: `/pictures/stand/${id}.avif`, width: 320, height: 320 });
