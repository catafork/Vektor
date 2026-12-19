import { useCallback, useEffect, useRef, useState } from "react";
import {
  Download,
  Maximize,
  Pause,
  Play,
  RefreshCw,
  RotateCcw,
  ZoomIn,
  ZoomOut,
} from "lucide-react";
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
  const viewportRef = useRef<HTMLDivElement>(null);
  const [isPlaying, setIsPlaying] = useState(false);
  const [speed, setSpeed] = useState(1);
  const [zoom, setZoom] = useState(100);
  const [videoError, setVideoError] = useState(false);
  const [playbackError, setPlaybackError] = useState<string | null>(null);
  const [fullscreenError, setFullscreenError] = useState<string | null>(null);
  const [isFullscreen, setIsFullscreen] = useState(false);
  const previousUrlRef = useRef<string | null>(null);
  const reportPlaybackFailure = useCallback((error: unknown) => {
    setIsPlaying(false);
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
      setZoom(100);
      video.load();
      video.play().catch(reportPlaybackFailure);
    }
    video.playbackRate = speed;
  }, [fullVideoUrl, speed, reportPlaybackFailure]);

  useEffect(() => {
    const syncFullscreen = () => setIsFullscreen(document.fullscreenElement === viewportRef.current);
    document.addEventListener("fullscreenchange", syncFullscreen);
    return () => document.removeEventListener("fullscreenchange", syncFullscreen);
  }, []);

  const retryVideo = useCallback(() => {
    const video = videoRef.current;
    if (!video) return;
    setVideoError(false);
    setPlaybackError(null);
    video.load();
    video.play().catch(reportPlaybackFailure);
  }, [reportPlaybackFailure]);

  const togglePlayback = useCallback(async () => {
    const video = videoRef.current;
    if (!video) return;
    if (video.paused) {
      setPlaybackError(null);
      try {
        await video.play();
      } catch (error: unknown) {
        reportPlaybackFailure(error);
      }
    } else {
      video.pause();
    }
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

  const toggleFullscreen = useCallback(async () => {
    setFullscreenError(null);
    try {
      if (document.fullscreenElement === viewportRef.current) {
        await document.exitFullscreen();
      } else {
        await viewportRef.current?.requestFullscreen();
      }
    } catch (error) {
      setFullscreenError(
        error instanceof Error ? error.message : "Fullscreen is not available in this browser.",
      );
    }
  }, []);

  return (
    <section className="simulation-stage flex min-h-0 min-w-0 flex-1 flex-col" aria-label="Simulation canvas">
      <div className="simulation-view" ref={viewportRef}>
        <div className="canvas-toolbar" role="toolbar" aria-label="Simulation canvas controls">
          <div className="zoom-controls" aria-label="Zoom controls">
            <button
              type="button"
              onClick={() => setZoom((value) => Math.max(50, value - 10))}
              disabled={!fullVideoUrl || zoom <= 50}
              className="canvas-control"
              aria-label="Zoom out"
              title="Zoom out"
            >
              <ZoomOut size={16} />
            </button>
            <span className="zoom-value mono" aria-live="polite">{zoom}%</span>
            <button
              type="button"
              onClick={() => setZoom((value) => Math.min(200, value + 10))}
              disabled={!fullVideoUrl || zoom >= 200}
              className="canvas-control"
              aria-label="Zoom in"
              title="Zoom in"
            >
              <ZoomIn size={16} />
            </button>
            <button
              type="button"
              onClick={() => setZoom(100)}
              disabled={!fullVideoUrl || zoom === 100}
              className="canvas-text-control"
            >
              Reset zoom
            </button>
          </div>

          <div className="playback-controls">
            {fullVideoUrl && (
              <>
                <button
                  type="button"
                  onClick={() => void resetPlayback()}
                  className="canvas-control"
                  aria-label="Restart simulation"
                  title="Restart simulation"
                >
                  <RotateCcw size={15} />
                </button>
                <button
                  type="button"
                  onClick={() => void togglePlayback()}
                  className="canvas-control playback-toggle"
                  aria-label={isPlaying ? "Pause simulation" : "Play simulation"}
                  title={isPlaying ? "Pause" : "Play"}
                >
                  {isPlaying ? <Pause size={15} /> : <Play size={15} fill="currentColor" />}
                </button>
                <span className={`playback-state ${isPlaying ? "is-playing" : ""}`}>
                  {isPlaying ? "Playing" : "Paused"}
                </span>
              </>
            )}
            <button
              type="button"
              onClick={() => void toggleFullscreen()}
              className="canvas-control"
              aria-label={isFullscreen ? "Exit fullscreen" : "Enter fullscreen"}
              title={isFullscreen ? "Exit fullscreen" : "Fullscreen"}
            >
              <Maximize size={15} />
            </button>
          </div>
        </div>

        <div className="simulation-canvas">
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
              style={{ transform: `scale(${zoom / 100})` }}
              onPlay={() => {
                setIsPlaying(true);
                setPlaybackError(null);
              }}
              onPause={() => setIsPlaying(false)}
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

          {fullscreenError && (
            <p className="fullscreen-error" role="alert">{fullscreenError}</p>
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
