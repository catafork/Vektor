/// <reference types="vite/client" />

import type {
  EngineMode,
  GenerateResponse,
  HealthResponse,
  Job,
  JobError,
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

async function fetchWithTimeout(
  url: string,
  init: RequestInit = {},
  timeoutMs = 30000,
): Promise<Response> {
  const controller = new AbortController();
  const externalSignal = init.signal;
  const onExternalAbort = () => controller.abort();
  if (externalSignal) {
    if (externalSignal.aborted) controller.abort();
    else externalSignal.addEventListener("abort", onExternalAbort, { once: true });
  }
  const timer = setTimeout(() => controller.abort(), timeoutMs);
  try {
    return await fetch(url, { ...init, signal: controller.signal });
  } catch (err) {
    if (err instanceof DOMException && err.name === "AbortError" && !externalSignal?.aborted) {
      throw new Error("Request timed out while waiting for the backend server.");
    }
    if (err instanceof TypeError) {
      throw new Error("Could not reach the backend server. Check that it is running.");
    }
    throw err;
  } finally {
    clearTimeout(timer);
    externalSignal?.removeEventListener("abort", onExternalAbort);
  }
}

export async function fetchHealth(signal?: AbortSignal): Promise<HealthResponse> {
  const response = await fetchWithTimeout(`${baseUrl()}/health`, { signal }, 10000);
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
