import { useCallback, useRef, useState } from "react";
import type { EngineMode, HealthResponse, Job, HistoryEntry } from "@/types/api";
import {
  fetchHealth,
  generateSimulation,
  fetchJob,
  renderScene,
  videoUrl,
} from "@/api/vektor";

const POLL_INTERVAL = 400;
const HISTORY_KEY = "catalyst_history";
const MAX_HISTORY = 25;

function getRequestErrorMessage(error: unknown, fallback: string): string {
  if (error instanceof TypeError && /fetch/i.test(error.message)) {
    return "Could not connect to the backend. Check that it is running, then try again.";
  }
  return error instanceof Error ? error.message : fallback;
}

export interface UseSimulationJobReturn {
  job: Job | null;
  status: "idle" | "submitting" | "polling" | "done" | "failed";
  error: string | null;
  isOnline: boolean | null;
  health: HealthResponse | null;
  history: HistoryEntry[];
  fullVideoUrl: string | null;
  submit: (fields: { prompt?: string; image?: File | null; engine_mode?: EngineMode }) => Promise<void>;
  render: (body: Parameters<typeof renderScene>[0]) => Promise<void>;
  retry: () => void;
  cancel: () => void;
  checkHealth: () => Promise<void>;
  clearError: () => void;
  loadHistory: () => void;
  removeHistory: (id: string) => void;
}

export function useSimulationJob(): UseSimulationJobReturn {
  const [job, setJob] = useState<Job | null>(null);
  const [status, setStatus] = useState<"idle" | "submitting" | "polling" | "done" | "failed">("idle");
  const [error, setError] = useState<string | null>(null);
  const [isOnline, setIsOnline] = useState<boolean | null>(null);
  const [health, setHealth] = useState<HealthResponse | null>(null);
  const [history, setHistory] = useState<HistoryEntry[]>([]);

  const abortRef = useRef<AbortController | null>(null);
  const pollRef = useRef<ReturnType<typeof setInterval> | null>(null);
  const lastRequestIdRef = useRef(0);

  const clearPoll = useCallback(() => {
    if (pollRef.current) {
      clearInterval(pollRef.current);
      pollRef.current = null;
    }
  }, []);

  const cancel = useCallback(() => {
    clearPoll();
    abortRef.current?.abort();
    abortRef.current = null;
    setStatus("idle");
    setError(null);
  }, [clearPoll]);

  const clearError = useCallback(() => setError(null), []);

  const checkHealth = useCallback(async () => {
    try {
      const health = await fetchHealth();
      setHealth(health);
      setIsOnline(health.status === "ok");
    } catch {
      setHealth(null);
      setIsOnline(false);
    }
  }, []);

  const loadHistory = useCallback(() => {
    try {
      const raw = localStorage.getItem(HISTORY_KEY);
      if (raw) {
        setHistory(JSON.parse(raw));
      }
    } catch {
      setHistory([]);
    }
  }, []);

  const saveHistory = useCallback((entry: HistoryEntry) => {
    setHistory((prev) => {
      const next = [entry, ...prev.filter((h) => h.id !== entry.id)].slice(0, MAX_HISTORY);
      try {
        localStorage.setItem(HISTORY_KEY, JSON.stringify(next));
      } catch {
        // storage quota, ignore
      }
      return next;
    });
  }, []);

  const removeHistory = useCallback((id: string) => {
    setHistory((prev) => {
      const next = prev.filter((h) => h.id !== id);
      try {
        localStorage.setItem(HISTORY_KEY, JSON.stringify(next));
      } catch {
        // ignore
      }
      return next;
    });
  }, []);

  const startPolling = useCallback(
    (jobId: string) => {
      clearPoll();
      let ticks = 0;
      pollRef.current = setInterval(async () => {
        ticks++;
        if (ticks > 300) {
          // ~2 minute cap
          clearPoll();
          return;
        }
        try {
          const updated = await fetchJob(jobId, abortRef.current?.signal);
          setJob(updated);
          if (updated.status === "done" || updated.status === "failed") {
            clearPoll();
            setStatus(updated.status === "done" ? "done" : "failed");
            if (updated.status === "done" && updated.video_url) {
              const entry: HistoryEntry = {
                id: updated.job_id,
                prompt: null,
                filename: null,
                engine: updated.engine ?? null,
                scene: updated.scene ?? null,
                params: updated.params ?? null,
                steps: updated.steps ?? [],
                video_url: updated.video_url,
                created_at: Date.now(),
              };
              saveHistory(entry);
            }
          }
        } catch (err) {
          if ((err as Error).name === "AbortError") return;
          clearPoll();
          setStatus("failed");
          setError(getRequestErrorMessage(err, "Failed to poll job"));
        }
      }, POLL_INTERVAL);
    },
    [clearPoll, saveHistory],
  );

  const submit = useCallback(
    async (fields: { prompt?: string; image?: File | null; engine_mode?: EngineMode }) => {
      cancel();
      setError(null);
      setStatus("submitting");
      abortRef.current = new AbortController();
      const requestId = ++lastRequestIdRef.current;

      try {
        const response = await generateSimulation(fields, abortRef.current.signal);
        if (requestId !== lastRequestIdRef.current) return;
        setJob(null);
        setStatus("polling");
        startPolling(response.job_id);
      } catch (err) {
        if (requestId !== lastRequestIdRef.current) return;
        if ((err as Error).name === "AbortError") {
          setStatus("idle");
          return;
        }
        setStatus("failed");
        setError(getRequestErrorMessage(err, "Submit failed"));
      }
    },
    [cancel, startPolling],
  );

  const render = useCallback(
    async (body: Parameters<typeof renderScene>[0]) => {
      cancel();
      setError(null);
      setStatus("submitting");
      abortRef.current = new AbortController();
      const requestId = ++lastRequestIdRef.current;

      try {
        const response = await renderScene(body, abortRef.current.signal);
        if (requestId !== lastRequestIdRef.current) return;
        setStatus("polling");
        startPolling(response.job_id);
      } catch (err) {
        if (requestId !== lastRequestIdRef.current) return;
        if ((err as Error).name === "AbortError") {
          setStatus("idle");
          return;
        }
        setStatus("failed");
        setError(getRequestErrorMessage(err, "Render failed"));
      }
    },
    [cancel, startPolling],
  );

  const retry = useCallback((): void => {
    // Retry is handled by re-submitting from the caller with stored fields.
    cancel();
  }, [cancel]);

  return {
    job,
    status,
    error,
    isOnline,
    health,
    history,
    fullVideoUrl: job ? videoUrl(job) : null,
    submit,
    render,
    retry,
    cancel,
    checkHealth,
    clearError,
    loadHistory,
    removeHistory,
  };
}
