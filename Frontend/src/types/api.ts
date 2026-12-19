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
