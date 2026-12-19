export type Engine = "3d_contyer" | "2d_math";
export type EngineMode = "3d" | "2d";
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
  params: Record<string, JsonValue>;
  storyboard: Record<string, unknown> | null;
}

export interface RenderResponse {
  job_id: string;
}

export interface ExplanationSpec {
  overview: string;
  key_formulas: string[];
  steps: string[];
  scene_notes: string[];
  takeaway: string;
}

export interface Job {
  job_id: string;
  status: JobStatus;
  engine: Engine | null;
  engine_used?: string | null;
  scene: string | null;
  params: Record<string, JsonValue> | null;
  steps: string[];
  explanation?: ExplanationSpec | null;
  storyboard?: Record<string, unknown> | null;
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
  engine_used?: string | null;
  scene: string | null;
  params: Record<string, unknown> | null;
  steps: string[];
  video_url: string | null;
  created_at: number;
}

export const DEMO_PRESETS: { label: string; prompt: string; scene: string; engine: Engine }[] = [
  {
    label: "A ball is launched from the ground at 25 m/s at 45° (g = 9.8 m/s²)",
    prompt:
      "A ball is launched from the ground at 25 m/s at an angle of 45 degrees. Take g = 9.8 m/s². Find its maximum height, total flight time, and horizontal range.",
    scene: "projectile_motion",
    engine: "3d_contyer",
  },
  {
    label: "Find the derivative and tangent line of f(x) = x^2 - 4x + 3 at x = 3",
    prompt: "Find the derivative and tangent line of f(x) = x^2 - 4x + 3 at x = 3.",
    scene: "function_2d",
    engine: "2d_math",
  },
  {
    label: "Insert 50, 30, 70, 20, 40, 60, 80 into a Binary Search Tree",
    prompt:
      "Insert the values 50, 30, 70, 20, 40, 60, 80 into a Binary Search Tree step by step.",
    scene: "bst_insert",
    engine: "2d_math",
  },
  {
    label: "Neural network forward pass [0.8, 0.4] through 2-3-1 ReLU",
    prompt:
      "Visualize a neural network forward pass with inputs [0.8, 0.4] through a 2-3-1 network using ReLU activation.",
    scene: "nn_forward",
    engine: "2d_math",
  },
];
