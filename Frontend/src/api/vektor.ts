/// <reference types="vite/client" />

import type {
  EngineMode,
  GenerateResponse,
  HealthResponse,
  Job,
  JobError,
  RenderRequest,
  RenderResponse,
} from "@/types/api";

function baseUrl(): string {
  const raw = import.meta.env.VITE_API_BASE_URL || "http://127.0.0.1:8000";
  return raw.replace(/\/+$/, "");
}

async function parseJson<T>(response: Response): Promise<T> {
  const text = await response.text();
  if (!text) {
    return undefined as unknown as T;
  }
  try {
    return JSON.parse(text) as T;
  } catch {
    return undefined as unknown as T;
  }
}

function extractError(response: Response, body: JobError): string {
  if (body.message) return body.message;
  if (body.detail) return String(body.detail);
  return `${response.status} ${response.statusText}`;
}

export async function fetchHealth(signal?: AbortSignal): Promise<HealthResponse> {
  const response = await fetch(`${baseUrl()}/health`, { signal });
  if (!response.ok) {
    const body = (await parseJson<JobError>(response)) || {};
    throw new Error(extractError(response, body));
  }
  return (await parseJson<HealthResponse>(response)) as HealthResponse;
}

export async function generateSimulation(
  fields: { prompt?: string; image?: File | null; engine_mode?: EngineMode },
  signal?: AbortSignal,
): Promise<GenerateResponse> {
  const { prompt, image, engine_mode = "3d" } = fields;
  const formData = new FormData();
  let hasFields = false;
  if (prompt !== undefined && prompt !== null && prompt !== "") {
    formData.append("prompt", prompt);
    hasFields = true;
  }
  if (image) {
    formData.append("image", image);
    hasFields = true;
  }
  if (!hasFields) {
    throw new Error("A prompt or image is required");
  }
  formData.append("engine_mode", engine_mode);

  const response = await fetch(`${baseUrl()}/generate`, {
    method: "POST",
    body: formData,
    signal,
  });
  if (!response.ok) {
    const body = (await parseJson<JobError>(response)) || {};
    throw new Error(extractError(response, body));
  }
  return (await parseJson<GenerateResponse>(response)) as GenerateResponse;
}

export async function renderScene(
  body: RenderRequest,
  signal?: AbortSignal,
): Promise<RenderResponse> {
  const response = await fetch(`${baseUrl()}/render`, {
    method: "POST",
    headers: { "Content-Type": "application/json" },
    body: JSON.stringify(body),
    signal,
  });
  if (!response.ok) {
    const err = (await parseJson<JobError>(response)) || {};
    throw new Error(extractError(response, err));
  }
  return (await parseJson<RenderResponse>(response)) as RenderResponse;
}

export async function fetchJob(jobId: string, signal?: AbortSignal): Promise<Job> {
  const response = await fetch(`${baseUrl()}/jobs/${encodeURIComponent(jobId)}`, {
    signal,
  });
  if (!response.ok) {
    const body = (await parseJson<JobError>(response)) || {};
    throw new Error(extractError(response, body));
  }
  return (await parseJson<Job>(response)) as Job;
}

export function videoUrl(job: Job): string | null {
  if (!job.video_url) return null;
  const base = baseUrl();
  return job.video_url.startsWith("http")
    ? job.video_url
    : `${base}${job.video_url.startsWith("/") ? "" : "/"}${job.video_url}`;
}
