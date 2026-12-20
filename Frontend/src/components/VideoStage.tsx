import { memo, useCallback, useEffect, useRef, useState } from "react";
import {
  Download,
  Maximize2,
  Minimize2,
  RefreshCw,
  RotateCcw,
} from "lucide-react";
import type { Job } from "@/types/api";

interface VideoStageProps {
  job: Job | null;
  fullVideoUrl: string | null;
  isUpdating: boolean;
  onDownload: () => void;
}

function VideoStage({
  job,
  fullVideoUrl,
  isUpdating,
  onDownload,
}: VideoStageProps) {
  const viewRef = useRef<HTMLDivElement>(null);
  const videoRef = useRef<HTMLVideoElement>(null);
  const [speed, setSpeed] = useState(1);
  const [isFullscreen, setIsFullscreen] = useState(false);
  const [videoError, setVideoError] = useState(false);
  const [fullscreenError, setFullscreenError] = useState<string | null>(null);
  const [playbackError, setPlaybackError] = useState<string | null>(null);
  const previousUrlRef = useRef<string | null>(null);
  const reportPlaybackFailure = useCallback((error: unknown) => {
    setPlaybackError(
      error instanceof Error
        ? `Playback could not start: ${error.message}`
        : "Playback could not start. Press Play to try again.",
    );
  }, []);

  useEffect(() => {
    const video = videoRef.current;
    if (!video || !fullVideoUrl) return;
    if (previousUrlRef.current !== fullVideoUrl) {
      previousUrlRef.current = fullVideoUrl;
      setVideoError(false);
      setPlaybackError(null);
      video.load();
      video.play().catch(reportPlaybackFailure);
    }
    video.playbackRate = speed;
  }, [fullVideoUrl, speed, reportPlaybackFailure]);

  useEffect(() => {
    const updateFullscreen = () => {
      setIsFullscreen(document.fullscreenElement === viewRef.current);
      setFullscreenError(null);
    };
    document.addEventListener("fullscreenchange", updateFullscreen);
    return () => document.removeEventListener("fullscreenchange", updateFullscreen);
  }, []);

  const toggleFullscreen = useCallback(async () => {
    const view = viewRef.current;
    if (!view) return;

    const shouldExit = document.fullscreenElement === view;
    try {
      if (shouldExit) {
        await document.exitFullscreen();
      } else {
        await view.requestFullscreen();
      }
      setFullscreenError(null);
    } catch (error: unknown) {
      const action = shouldExit ? "exit" : "enter";
      const reason = error instanceof Error ? `: ${error.message}` : ".";
      setFullscreenError(`Could not ${action} fullscreen${reason}`);
    }
  }, []);

  const retryVideo = useCallback(() => {
    const video = videoRef.current;
    if (!video) return;
    setVideoError(false);
    setPlaybackError(null);
    video.load();
    video.play().catch(reportPlaybackFailure);
  }, [reportPlaybackFailure]);

  const resetPlayback = useCallback(async () => {
    const video = videoRef.current;
    if (!video) return;
    video.currentTime = 0;
    setPlaybackError(null);
    try {
      await video.play();
    } catch (error: unknown) {
      reportPlaybackFailure(error);
    }
  }, [reportPlaybackFailure]);

  return (
    <section className="simulation-stage flex min-h-0 min-w-0 flex-1 flex-col" aria-label="Simulation canvas">
      <div ref={viewRef} className="simulation-view">
        <div className="canvas-toolbar" role="toolbar" aria-label="Simulation canvas controls">
          <div className="canvas-view-controls">
            <button
              type="button"
              onClick={() => void toggleFullscreen()}
              className="canvas-control"
              aria-label={isFullscreen ? "Exit fullscreen" : "Enter fullscreen"}
              aria-pressed={isFullscreen}
              title={isFullscreen ? "Exit fullscreen" : "Enter fullscreen"}
            >
              {isFullscreen ? (
                <Minimize2 size={16} aria-hidden="true" />
              ) : (
                <Maximize2 size={16} aria-hidden="true" />
              )}
            </button>
          </div>

          {fullVideoUrl && (
            <div className="playback-controls">
              <button
                type="button"
                onClick={() => void resetPlayback()}
                className="canvas-control"
                aria-label="Restart simulation"
                title="Restart simulation"
              >
                <RotateCcw size={15} />
              </button>
            </div>
          )}
        </div>

        <div className="simulation-canvas">
          {fullscreenError && (
            <p className="fullscreen-error" role="alert">{fullscreenError}</p>
          )}

          {fullVideoUrl && (
            <video
              ref={videoRef}
              key={fullVideoUrl}
              src={fullVideoUrl}
              autoPlay
              loop
              muted
              playsInline
              controls
              aria-label="Rendered simulation"
              className="simulation-video"
              onPlay={() => {
                setPlaybackError(null);
              }}
              onError={() => {
                setVideoError(true);
                setPlaybackError(null);
              }}
            />
          )}

          {!fullVideoUrl && (
            <div className="empty-canvas-state">
              {isUpdating ? (
                <>
                  <RefreshCw size={18} className="mx-auto mb-4 animate-spin text-accent" aria-hidden="true" />
                  <p className="text-sm font-semibold text-text">
                    {job?.status === "routing" ? "Analyzing the problem" : "Rendering simulation"}
                  </p>
                  <p className="mt-1 text-sm leading-5 text-muted">
                    The result will appear here when it is ready.
                  </p>
                </>
              ) : (
                <>
                  <h2>Ready to simulate</h2>
                  <p>Describe a problem to begin.</p>
                </>
              )}
            </div>
          )}

          {isUpdating && fullVideoUrl && (
            <div className="updating-overlay">
              <RefreshCw size={18} className="animate-spin text-accent" aria-hidden="true" />
              <span>Updating simulation</span>
            </div>
          )}

          {videoError && (
            <div className="video-error-state" role="alert">
              <p className="font-semibold text-text">Video could not be loaded</p>
              <p className="mt-1 max-w-xs text-sm leading-5 text-muted">
                Check the backend connection, then try the video again.
              </p>
              <button type="button" onClick={retryVideo} className="secondary-button mt-3 min-h-10">
                <RefreshCw size={14} />
                Retry video
              </button>
            </div>
          )}

          {playbackError && !videoError && (
            <p className="playback-error" role="alert">{playbackError}</p>
          )}
        </div>
      </div>

      {fullVideoUrl && (
        <div className="simulation-meta">
          <div className="simulation-meta-values">
            {job && (
              <>
                <span className="mono truncate">{job.scene ?? "Simulation"}</span>
                {job.render_time_sec != null && (
                  <span className="mono shrink-0">{job.render_time_sec.toFixed(2)} s</span>
                )}
                {job.cached && <span className="status-cached">Cached</span>}
              </>
            )}
          </div>
          <div className="simulation-meta-actions">
            <label htmlFor="playback-speed">Speed</label>
            <select
              id="playback-speed"
              value={speed}
              onChange={(event) => setSpeed(Number(event.target.value))}
              className="playback-speed-select"
            >
              {[0.5, 1, 1.5].map((rate) => (
                <option key={rate} value={rate}>{rate}×</option>
              ))}
            </select>
            <button
              type="button"
              onClick={onDownload}
              className="quiet-icon-button"
              aria-label="Download simulation video"
              title="Download MP4"
            >
              <Download size={15} />
            </button>
          </div>
        </div>
      )}
    </section>
  );
}

export default memo(VideoStage);
