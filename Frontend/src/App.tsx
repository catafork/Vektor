import {
  useCallback,
  useEffect,
  useLayoutEffect,
  useMemo,
  useRef,
  useState,
  type KeyboardEvent as ReactKeyboardEvent,
} from "react";
import Header from "@/components/Header";
import NavigationRail, { type AppSection } from "@/components/NavigationRail";
import PromptComposer from "@/components/PromptComposer";
import SettingsDialog from "@/components/SettingsDialog";
import VideoStage from "@/components/VideoStage";
import StepsPanel from "@/components/StepsPanel";
import WhatIfControls from "@/components/WhatIfControls";
import StatusBanner from "@/components/StatusBanner";
import { useSimulationJob } from "@/hooks/useSimulationJob";
import type { Job } from "@/types/api";

type Theme = "light" | "dark";

const THEME_STORAGE_KEY = "vektor-theme";

function getInitialTheme(): Theme {
  const savedTheme = window.localStorage.getItem(THEME_STORAGE_KEY);
  if (savedTheme === "light" || savedTheme === "dark") return savedTheme;
  return window.matchMedia("(prefers-color-scheme: dark)").matches ? "dark" : "light";
}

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
  const [theme, setTheme] = useState<Theme>(getInitialTheme);
  const {
    job,
    status,
    error,
    isOnline,
    health,
    history,
    submit,
    render,
    checkHealth,
    clearError,
    loadHistory,
    removeHistory,
  } = useSimulationJob();
  const [isUpdating, setIsUpdating] = useState(false);
  const [preservedSteps, setPreservedSteps] = useState<string[]>([]);
  const [activeJob, setActiveJob] = useState<Job | null>(null);
  const [activePanel, setActivePanel] = useState<"controls" | "steps">("controls");
  const [activeSection, setActiveSection] = useState<AppSection>("home");
  const [settingsOpen, setSettingsOpen] = useState(false);
  const [historyOpen, setHistoryOpen] = useState(false);
  const mainRef = useRef<HTMLElement | null>(null);
  const editorRef = useRef<HTMLElement | null>(null);
  const controlsTabRef = useRef<HTMLButtonElement>(null);
  const stepsTabRef = useRef<HTMLButtonElement>(null);

  useLayoutEffect(() => {
    document.documentElement.dataset.theme = theme;
    document.documentElement.style.colorScheme = theme;
    window.localStorage.setItem(THEME_STORAGE_KEY, theme);
    document
      .querySelector('meta[name="theme-color"]')
      ?.setAttribute("content", theme === "dark" ? "#14161A" : "#F7F7F8");
  }, [theme]);

  useEffect(() => {
    loadHistory();
    checkHealth();
  }, [loadHistory, checkHealth]);

  const handleSubmit = useCallback(
    (fields: Parameters<typeof submit>[0]) => {
      setActiveJob(null);
      setPreservedSteps([]);
      return submit(fields);
    },
    [submit],
  );

  const displayJob = activeJob ?? job;
  const fullVideoUrl = useMemo(
    () => resolveVideoUrl(displayJob?.video_url ?? null),
    [displayJob],
  );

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

  const handleSubmit = useCallback(
    async (fields: { prompt?: string; image?: File | null }) => {
      setActiveJob(null);
      setPreservedSteps([]);
      await submit(fields);
    },
    [submit],
  );

  const handleRender = useCallback(
    async (body: Parameters<typeof render>[0]) => {
      setActiveJob(null);
      await render(body);
    },
    [render],
  );

  const handleNavigate = useCallback((section: AppSection) => {
    setActiveSection(section);
    if (section === "history") {
      setHistoryOpen(true);
      return;
    }
    if (section === "settings") {
      setSettingsOpen(true);
      return;
    }
    if (section === "library") {
      document.getElementById("preset-library")?.scrollIntoView({
        behavior: window.matchMedia("(prefers-reduced-motion: reduce)").matches ? "auto" : "smooth",
        block: "nearest",
      });
      return;
    }
    if (window.matchMedia("(min-width: 768px)").matches) {
      editorRef.current?.scrollTo({ top: 0 });
    } else {
      mainRef.current?.scrollTo({ top: 0 });
    }
  }, []);

  const handlePanelKeyDown = (event: ReactKeyboardEvent<HTMLDivElement>) => {
    if (!["ArrowLeft", "ArrowRight", "Home", "End"].includes(event.key)) return;
    event.preventDefault();

    const nextPanel =
      event.key === "Home"
        ? "controls"
        : event.key === "End"
          ? "steps"
          : activePanel === "controls"
            ? "steps"
            : "controls";
    setActivePanel(nextPanel);
    (nextPanel === "controls" ? controlsTabRef : stepsTabRef).current?.focus();
  };

  return (
    <div className="app-shell flex h-[100dvh] min-h-0 min-w-0 flex-col bg-bg text-text">
      <Header
        theme={theme}
        onThemeChange={setTheme}
        onHistorySelect={handleHistorySelect}
        historyOpen={historyOpen}
        onOpenHistory={() => setHistoryOpen(true)}
        onCloseHistory={() => setHistoryOpen(false)}
        isOnline={isOnline}
        health={health}
        checkHealth={checkHealth}
        history={history}
        removeHistory={removeHistory}
      />

      <div className="app-content flex min-h-0 min-w-0 flex-1">
        <NavigationRail active={activeSection} onNavigate={handleNavigate} mode="desktop" />

        <main ref={mainRef} className="app-main min-h-0 min-w-0 flex-1">
          <aside ref={editorRef} className="problem-panel min-w-0">
            <PromptComposer
              submit={handleSubmit}
              status={status}
              error={error}
              clearError={clearError}
              onShowAllPresets={() => handleNavigate("library")}
            />
            <div className="status-banner-slot">
              <StatusBanner job={displayJob} status={status} />
            </div>
          </aside>

          <section className="workspace-column flex min-h-0 min-w-0 flex-col">
            <VideoStage
              job={displayJob}
              fullVideoUrl={fullVideoUrl}
              isUpdating={isUpdating}
              onDownload={() => {
                if (!fullVideoUrl || !displayJob) return;
                const link = document.createElement("a");
                link.href = fullVideoUrl;
                link.download = `vektor-${displayJob.job_id}.mp4`;
                document.body.appendChild(link);
                link.click();
                document.body.removeChild(link);
              }}
            />

            <div className="details-shelf shrink-0 border-t border-border">
              <div
                className="details-tabs flex items-stretch gap-5"
                role="tablist"
                aria-label="Simulation details"
                onKeyDown={handlePanelKeyDown}
              >
                <button
                  ref={controlsTabRef}
                  type="button"
                  id="controls-tab"
                  role="tab"
                  aria-selected={activePanel === "controls"}
                  aria-controls="controls-panel"
                  tabIndex={activePanel === "controls" ? 0 : -1}
                  onClick={() => setActivePanel("controls")}
                  className={`border-b-2 px-1 text-xs transition-colors focus-visible:outline-offset-[-2px] ${
                    activePanel === "controls"
                      ? "border-accent text-text"
                      : "border-transparent text-muted hover:text-text"
                  }`}
                >
                  What-if controls
                </button>
                <button
                  ref={stepsTabRef}
                  type="button"
                  id="steps-tab"
                  role="tab"
                  aria-selected={activePanel === "steps"}
                  aria-controls="steps-panel"
                  tabIndex={activePanel === "steps" ? 0 : -1}
                  onClick={() => setActivePanel("steps")}
                  className={`border-b-2 px-1 text-xs transition-colors focus-visible:outline-offset-[-2px] ${
                    activePanel === "steps"
                      ? "border-accent text-text"
                      : "border-transparent text-muted hover:text-text"
                  }`}
                >
                  Solution steps
                </button>
              </div>
              <div
                id="controls-panel"
                role="tabpanel"
                aria-labelledby="controls-tab"
                tabIndex={0}
                hidden={activePanel !== "controls"}
                className="details-panel"
              >
                <WhatIfControls
                  job={displayJob}
                  status={status}
                  render={handleRender}
                  setPreservedSteps={setPreservedSteps}
                />
              </div>
              <div
                id="steps-panel"
                role="tabpanel"
                aria-labelledby="steps-tab"
                tabIndex={0}
                hidden={activePanel !== "steps"}
                className="details-panel"
              >
                <StepsPanel
                  job={
                    displayJob
                      ? {
                          ...displayJob,
                          steps: preservedSteps.length ? preservedSteps : displayJob.steps,
                        }
                      : null
                  }
                />
              </div>
            </div>
          </section>
        </main>
      </div>

      <NavigationRail active={activeSection} onNavigate={handleNavigate} mode="mobile" />

      {settingsOpen && (
        <SettingsDialog
          theme={theme}
          onThemeChange={setTheme}
          onClose={() => setSettingsOpen(false)}
        />
      )}
    </div>
  );
}
