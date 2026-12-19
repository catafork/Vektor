import { useCallback, useEffect, useRef, useState } from "react";
import { Download, Play, RefreshCw } from "lucide-react";
import type { Job } from "@/types/api";

interface VideoStageProps {
  job: Job | null;
  fullVideoUrl: string | null;
  isUpdating: boolean;
  onDownload: () => void;
}

export default function VideoStage({
  job,
  fullVideoUrl,
  isUpdating,
  onDownload,
}: VideoStageProps) {
  const videoRef = useRef<HTMLVideoElement>(null);
  const [isPlaying, setIsPlaying] = useState(true);
  const [speed, setSpeed] = useState(1);
  const prevUrlRef = useRef<string | null>(null);

  useEffect(() => {
    const video = videoRef.current;
    if (!video || !fullVideoUrl) return;
    if (prevUrlRef.current !== fullVideoUrl) {
      prevUrlRef.current = fullVideoUrl;
      video.load();
      video.play().catch(() => {
        // Autoplay may be blocked; user can press play.
        setIsPlaying(false);
      });
      setIsPlaying(true);
    }
    video.playbackRate = speed;
  }, [fullVideoUrl, speed]);

  const handleDownload = useCallback(() => {
    if (!fullVideoUrl) return;
    onDownload();
  }, [fullVideoUrl, onDownload]);

  const engineLabel = job?.engine === "3d_contyer" ? "3D Physics" : "2D Explainer";

  return (
    <section className="flex-1 flex flex-col min-w-0">
      <div className="flex-1 bg-[#0a0b0e] border border-border rounded-xl relative overflow-hidden flex items-center justify-center group">
        {isUpdating && job && fullVideoUrl && prevUrlRef.current && (
          <div className="absolute inset-0 bg-bg/60 backdrop-blur-sm flex flex-col items-center justify-center z-10">
            <RefreshCw size={20} strokeWidth={1.5} className="animate-spin text-accent mb-2" />
            <span className="text-xs text-muted">Updating simulation…</span>
          </div>
        )}
        <video
          ref={videoRef}
          key={fullVideoUrl || "empty"}
          src={fullVideoUrl || ""}
          autoPlay
          loop
          muted
          playsInline
          controls
          className="w-full h-full object-contain bg-[#0a0b0e] text-muted"
          onPlay={() => setIsPlaying(true)}
          onPause={() => setIsPlaying(false)}
          onError={() => {}}
        />
        {!fullVideoUrl && (
          <div className="flex flex-col items-center justify-center text-center p-8">
            <div className="w-12 h-12 rounded bg-[#1c212c] border border-border flex items-center justify-center mb-3">
              <Play size={20} strokeWidth={2} color="#f3f4f6" />
            </div>
            <p className="text-sm text-text">No simulation yet</p>
            <p className="text-[11px] text-muted mt-1">
              Submit a problem or adjust the What-If controls to render.
            </p>
          </div>
        )}
        {isUpdating && !job && (
          <div className="absolute inset-0 flex flex-col items-center justify-center z-10">
            <RefreshCw size={20} strokeWidth={1.5} className="animate-spin text-accent mb-2" />
            <span className="text-xs text-muted">Rendering…</span>
          </div>
        )}
        {!isPlaying && fullVideoUrl && (
          <button
            type="button"
            onClick={() => videoRef.current?.play()}
            className="absolute left-1/2 top-1/2 -translate-x-1/2 -translate-y-1/2 z-20 w-10 h-10 rounded-full bg-accent/90 text-bg flex items-center justify-center hover:bg-accent transition-colors"
            aria-label="Play"
          >
            <Play size={14} strokeWidth={2.5} />
          </button>
        )}
      </div>

      {job && fullVideoUrl && (
        <div className="mt-3 telemetry">
          <div className="flex flex-wrap items-center gap-3 text-xs">
            <span className="pill bg-[#1c212c] border border-[#374151] text-[#9ca3af]">{engineLabel}</span>
            <span className="pill bg-[#1c212c] border border-[#374151] text-[#9ca3af]">
              {job.scene ?? "—"}
            </span>
            {job.render_time_sec != null && (
              <span className="pill bg-[#1c212c] border border-[#374151] text-[#9ca3af]">
                {job.render_time_sec.toFixed(2)}s
              </span>
            )}
            {job.cached && (
              <>
                <span className="mx-1">•</span>
                <span className="pill bg-[#166534]/10 border-[#166534]/40 text-[#4ade80] text-[10px]">
                  Cached
                </span>
              </>
            )}
          </div>
          <div className="mt-2 flex items-center gap-3">
            <span className="text-muted">Speed</span>
            <div className="flex gap-1">
              {[0.5, 1, 1.5].map((s) => (
                <button
                  key={s}
                  onClick={() => setSpeed(s)}
                  className={`size-6 rounded text-[10px] font-medium transition-colors ${
                    speed === s
                      ? "bg-accent text-bg"
                      : "bg-[#1c212c] border border-[#374151] text-[#9ca3af] hover:text-text"
                  }`}
                >
                  {s}×
                </button>
              ))}
            </div>
            <button
              type="button"
              onClick={handleDownload}
              className="btn-ghost size-8 rounded hover:bg-[#1c212c] text-muted"
              disabled={!fullVideoUrl}
              title="Download MP4"
            >
              <Download size={16} strokeWidth={1.5} />
              <span className="sr-only">Download MP4</span>
            </button>
          </div>
        </div>
      )}
    </section>
  );
}
