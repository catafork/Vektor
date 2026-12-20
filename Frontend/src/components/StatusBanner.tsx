import type { Job } from "@/types/api";

const STAGE_LABELS: Record<string, string> = {
  queued: "Waiting to render",
  routing: "Analyzing the problem",
  rendering_video: "Rendering video",
  done: "Simulation ready",
  failed: "Render failed",
};

interface StatusBannerProps {
  job: Job | null;
  status: string;
}

export default function StatusBanner({ job, status }: StatusBannerProps) {
  const isSubmitting = status === "submitting";
  const isPolling = status === "polling";
  const isBusy = isSubmitting || isPolling;
  if (!job && !isBusy) return null;

  const stage =
    isBusy && (!job || job.status === "done" || job.status === "failed")
      ? isSubmitting
        ? "queued"
        : "rendering_video"
      : job?.status ?? status;
  const isFailed = stage === "failed";
  const isDone = stage === "done";
  const label = isSubmitting
    ? "Sending problem"
    : isPolling && !job
      ? "Preparing simulation"
      : STAGE_LABELS[stage] ?? stage;

  return (
    <div
      className={`flex min-w-0 items-start gap-2 border-l-2 py-1 pl-2 text-xs ${
        isFailed
          ? "border-danger text-danger"
          : isDone
            ? "border-success text-success"
            : "border-warn text-warn-text"
      }`}
      role="status"
      aria-live="polite"
    >
      <span className="min-w-0 flex-1">
        <span className="font-medium">{label}</span>
        {isFailed && job?.error && (
          <span className="mt-1 block break-words leading-5 text-muted">{job.error}</span>
        )}
      </span>
      {job?.engine && (
        <span className="shrink-0 rounded border border-border px-1.5 py-0.5 text-[10px] font-medium text-muted">
          {job.engine === "2d_math" || job.engine_used === "2d_manim" ? "2D Manim" : "3D Engine"}
        </span>
      )}
      {job?.cached && <span className="shrink-0 text-muted">Cached</span>}
      {isDone && job?.render_time_sec != null && (
        <span className="mono shrink-0 tabular-nums text-muted">
          {job.render_time_sec >= 10
            ? `${job.render_time_sec.toFixed(1)} s`
            : `${job.render_time_sec.toFixed(2)} s`}
        </span>
      )}
    </div>
  );
}
