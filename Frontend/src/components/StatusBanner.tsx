import type { Job } from "@/types/api";

const STAGE_LABELS: Record<string, string> = {
  queued: "Queued",
  routing: "Analyzing problem…",
  rendering_video: "Rendering video…",
  done: "Done",
  failed: "Failed",
};

const STAGE_TONES: Record<string, "ok" | "pending" | "error"> = {
  queued: "pending",
  routing: "pending",
  rendering_video: "pending",
  done: "ok",
  failed: "error",
};

interface StatusBannerProps {
  job: Job | null;
  status: string;
}

export default function StatusBanner({ job, status }: StatusBannerProps) {
  if (!job) return null;

  const tone = STAGE_TONES[status] ?? "pending";
  const label = STAGE_LABELS[status] ?? status;
  const error = job.error;

  return (
    <div className={`flex items-center gap-2 px-3 py-2 rounded-lg border text-xs font-medium ${
      tone === "ok"
        ? "bg-[#166534]/10 border-[#166534]/40 text-[#4ade80]"
        : tone === "error"
          ? "bg-[#7f1d1d]/10 border-[#7f1d1d]/40 text-[#f87171]"
          : "bg-[#1c212c] border-[#374151] text-[#9ca3af] animate-pulse"
    }`}>
      <span
        className="w-1.5 h-1.5 rounded-full"
        style={{
          backgroundColor:
            tone === "ok" ? "#4ade80" : tone === "error" ? "#f87171" : "#9ca3af",
        }}
      />
      <span>{label}</span>
      {job.cached && (
        <>
          <span className="mx-1">•</span>
          <span className="pill bg-[#166534]/10 border-[#166534]/40 text-[#4ade80] text-[10px]">Cached</span>
        </>
      )}
      {tone === "error" && error && (
        <>
          <span className="mx-1">•</span>
          <span className="truncate max-w-xs">{error}</span>
        </>
      )}
      {job.render_time_sec != null && tone === "ok" && (
        <>
          <span className="mx-1">•</span>
          <span>{job.render_time_sec.toFixed(2)}s</span>
        </>
      )}
    </div>
  );
}
