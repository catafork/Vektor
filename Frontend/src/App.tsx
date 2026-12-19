import { useCallback, useEffect, useMemo, useState } from "react";
import Header from "@/components/Header";
import PromptComposer from "@/components/PromptComposer";
import VideoStage from "@/components/VideoStage";
import StepsPanel from "@/components/StepsPanel";
import WhatIfControls from "@/components/WhatIfControls";
import StatusBanner from "@/components/StatusBanner";
import { useSimulationJob } from "@/hooks/useSimulationJob";
import type { Job } from "@/types/api";

function resolveVideoUrl(videoUrl: string | null): string | null {
  if (!videoUrl) return null;
  const base = (import.meta.env as Record<string, string> | undefined)?.VITE_API_BASE_URL
    ?? "http://127.0.0.1:8000";
  const stripped = base.replace(/\/+$/, "");
  return videoUrl.startsWith("http")
    ? videoUrl
    : `${stripped}${videoUrl.startsWith("/") ? "" : "/"}${videoUrl}`;
}

export default function App() {
  const {
    job,
    status,
    error,
    submit,
    render,
    clearError,
    loadHistory,
  } = useSimulationJob();
  const [isUpdating, setIsUpdating] = useState(false);
  const [preservedSteps, setPreservedSteps] = useState<string[]>([]);
  const [activeJob, setActiveJob] = useState<Job | null>(null);

  useEffect(() => {
    loadHistory();
  }, [loadHistory]);

  const handleSubmit = useCallback(
    (fields: Parameters<typeof submit>[0]) => {
      setActiveJob(null);
      setPreservedSteps([]);
      return submit(fields);
    },
    [submit],
  );

  const displayJob = activeJob ?? job;
  const fullVideoUrl = useMemo(() => resolveVideoUrl(displayJob?.video_url ?? null), [displayJob]);

  useEffect(() => {
    setIsUpdating(status === "submitting" || status === "polling");
  }, [status]);

  const handleHistorySelect = useCallback(
    (entry: {
      id: string;
      video_url: string | null;
      engine: string | null;
      scene: string | null;
      steps: string[];
      params: Record<string, unknown> | null;
    }) => {
      setActiveJob({
        job_id: entry.id,
        status: "done",
        engine: entry.engine as ("3d_contyer" | "2d_math") | null,
        scene: entry.scene ?? null,
        params: entry.params as Job["params"],
        steps: entry.steps,
        stage: "done",
        video_url: entry.video_url,
        cached: false,
        render_time_sec: null,
        elapsed_sec: null,
        error: null,
      });
      setPreservedSteps(entry.steps);
      setIsUpdating(false);
    },
    [],
  );

  return (
    <div className="flex flex-col h-screen overflow-hidden">
      <Header onHistorySelect={handleHistorySelect} />

      <main className="flex-1 overflow-y-auto p-4 sm:p-6 lg:p-8">
        <div className="grid grid-cols-1 lg:grid-cols-12 gap-6">
          <div className="lg:col-span-4 xl:col-span-3 min-w-0">
            <PromptComposer
              submit={handleSubmit}
              status={status}
              error={error}
              clearError={clearError}
            />
            <StatusBanner job={displayJob} status={status as Job["status"]} />
          </div>

          <div className="lg:col-span-8 xl:col-span-9 min-w-0">
            <VideoStage
              job={displayJob}
              fullVideoUrl={fullVideoUrl}
              isUpdating={isUpdating}
              onDownload={() => {
                if (!fullVideoUrl || !displayJob) return;
                const a = document.createElement("a");
                a.href = fullVideoUrl;
                a.download = `catalyst-${displayJob.job_id}.mp4`;
                document.body.appendChild(a);
                a.click();
                document.body.removeChild(a);
              }}
            />
          </div>
        </div>

        <div className="mt-6 grid grid-cols-1 lg:grid-cols-12 gap-6">
          <div className="lg:col-span-5 xl:col-span-4 min-w-0">
            <WhatIfControls
              job={displayJob}
              render={render}
              preservedSteps={preservedSteps}
              setPreservedSteps={setPreservedSteps}
            />
          </div>
          <div className="lg:col-span-7 xl:col-span-8 min-w-0">
            <StepsPanel
              job={{
                job_id: displayJob?.job_id ?? "",
                status: displayJob?.status ?? "queued",
                engine: displayJob?.engine ?? null,
                scene: displayJob?.scene ?? null,
                params: displayJob?.params ?? null,
                steps: preservedSteps.length ? preservedSteps : (displayJob?.steps ?? []),
                stage: displayJob?.stage ?? "queued",
                video_url: displayJob?.video_url ?? null,
                cached: displayJob?.cached ?? false,
                render_time_sec: displayJob?.render_time_sec ?? null,
                elapsed_sec: displayJob?.elapsed_sec ?? null,
                error: displayJob?.error ?? null,
              }}
            />
          </div>
        </div>
      </main>
    </div>
  );
}
