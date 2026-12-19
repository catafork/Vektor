export type Engine = "3d_contyer" | "2d_math";
export type JobStatus = "queued" | "routing" | "rendering_video" | "done" | "failed";
export type JsonValue =
  | string
  | number
  | boolean
  | null
  | JsonValue[]
  | { [key: string]: JsonValue };

export interface HealthResponse {
  dotnet: boolean;
  ffmpeg: boolean;
  ffprobe: boolean;
  contyer_dll: boolean;
  manimater_python: boolean;
  llm_mode: string;
  status: "ok" | "degraded" | "error";
}

export interface GenerateResponse {
  job_id: string;
}

export interface RenderRequest {
  engine: Engine;
  scene: string;
  params: Record<string, number | string | boolean | null>;
  storyboard: Record<string, unknown> | null;
}

export interface RenderResponse {
  job_id: string;
}

export interface Job {
  job_id: string;
  status: JobStatus;
  engine: Engine | null;
  scene: string | null;
  params: Record<string, JsonValue> | null;
  steps: string[];
  stage: JobStatus;
  video_url: string | null;
  cached: boolean;
  render_time_sec: number | null;
  elapsed_sec: number | null;
  error: string | null;
}

export interface JobError {
  detail?: string;
  message?: string;
}

export interface HistoryEntry {
  id: string;
  prompt: string | null;
  filename: string | null;
  engine: Engine | null;
  scene: string | null;
  params: Record<string, unknown> | null;
  steps: string[];
  video_url: string | null;
  created_at: number;
}

export const DEMO_PRESETS: { label: string; prompt: string; scene: string; engine: Engine }[] = [
  {
    label: "A ball is launched at 28 m/s at 45° from a 12m cliff",
    prompt: "A ball is launched at 28 m/s at 45° from a 12m cliff",
    scene: "projectile_motion",
    engine: "3d_contyer",
  },
  {
    label: "Plot y = sin(x) and explain amplitude and period",
    prompt: "Plot y = sin(x) and explain amplitude and period",
    scene: "function_plot",
    engine: "2d_math",
  },
  {
    label: "Visualize inserting [8, 3, 10, 1, 6, 14] into a Binary Search Tree",
    prompt: "Visualize inserting [8, 3, 10, 1, 6, 14] into a Binary Search Tree",
    scene: "bst_insert",
    engine: "2d_math",
  },
  {
    label: "Explain a 3-5-4-2 Neural Network forward pass",
    prompt: "Explain a 3-5-4-2 Neural Network forward pass",
    scene: "nn_forward",
    engine: "2d_math",
  },
];
