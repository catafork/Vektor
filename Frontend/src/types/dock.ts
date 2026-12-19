export type DockLayout =
  | "canvas-prompt-rail"
  | "studio-left"
  | "split-telemetry"
  | "theater-focus";

export const DEFAULT_DOCK_LAYOUT: DockLayout = "canvas-prompt-rail";

export const DOCK_LAYOUT_OPTIONS = [
  {
    id: "canvas-prompt-rail",
    title: "Canvas + prompt rail",
    description: "Canvas with right-side details.",
  },
  {
    id: "studio-left",
    title: "Studio left",
    description: "Prompt and details at left.",
  },
  {
    id: "split-telemetry",
    title: "Split telemetry",
    description: "Details below the canvas.",
  },
  {
    id: "theater-focus",
    title: "Theater focus",
    description: "Large canvas, tools on demand.",
  },
] as const satisfies readonly {
  id: DockLayout;
  title: string;
  description: string;
}[];

export function isDockLayout(value: string | null): value is DockLayout {
  return value !== null && DOCK_LAYOUT_OPTIONS.some((option) => option.id === value);
}
