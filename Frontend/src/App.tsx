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
import {
  DEFAULT_DOCK_LAYOUT,
  isDockLayout,
  type DockLayout,
} from "@/types/dock";
import type { Job } from "@/types/api";

type Theme = "light" | "dark";

const THEME_STORAGE_KEY = "vektor-theme";
const DOCK_LAYOUT_STORAGE_KEY = "vektor.dock.v1";

function getInitialTheme(): Theme {
  const savedTheme = window.localStorage.getItem(THEME_STORAGE_KEY);
  if (savedTheme === "light" || savedTheme === "dark") return savedTheme;
  return window.matchMedia("(prefers-color-scheme: dark)").matches ? "dark" : "light";
}

function getInitialDockLayout(): DockLayout {
  const savedLayout = window.localStorage.getItem(DOCK_LAYOUT_STORAGE_KEY);
  return isDockLayout(savedLayout) ? savedLayout : DEFAULT_DOCK_LAYOUT;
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
  const [dockLayout, setDockLayout] = useState<DockLayout>(getInitialDockLayout);
  const {
    job,
    status,
    error,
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
  const [theaterPanel, setTheaterPanel] = useState<"prompt" | "inspector" | null>(null);
  const mainRef = useRef<HTMLElement | null>(null);
  const editorRef = useRef<HTMLDivElement | null>(null);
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
    window.localStorage.setItem(DOCK_LAYOUT_STORAGE_KEY, dockLayout);
  }, [dockLayout]);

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
      const focusPrompt = () => {
        editorRef.current?.scrollTo({ top: 0 });
        document.getElementById("simulation-prompt")?.focus({ preventScroll: true });
      };
      if (dockLayout === "theater-focus" && window.matchMedia("(min-width: 901px)").matches) {
        setTheaterPanel("prompt");
        requestAnimationFrame(focusPrompt);
      } else if (window.matchMedia("(min-width: 901px)").matches) {
        focusPrompt();
      } else {
        document.getElementById("dock-prompt")?.scrollIntoView({
          behavior: window.matchMedia("(prefers-reduced-motion: reduce)").matches ? "auto" : "smooth",
          block: "start",
        });
        document.getElementById("simulation-prompt")?.focus({ preventScroll: true });
      }
      return;
    }
    if (dockLayout === "theater-focus" && window.matchMedia("(min-width: 901px)").matches) {
      setTheaterPanel("prompt");
      requestAnimationFrame(() => editorRef.current?.scrollTo({ top: 0 }));
      return;
    }
    if (window.matchMedia("(min-width: 901px)").matches) {
      editorRef.current?.scrollTo({ top: 0 });
    } else {
      mainRef.current?.scrollTo({ top: 0 });
    }
  }, [dockLayout]);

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
    <div
      className="app-shell flex h-[100dvh] min-h-0 min-w-0 flex-col bg-bg text-text"
      data-dock={dockLayout}
    >
      <Header
        theme={theme}
        onThemeChange={setTheme}
        onHistorySelect={handleHistorySelect}
        historyOpen={historyOpen}
        onOpenHistory={() => setHistoryOpen(true)}
        onCloseHistory={() => setHistoryOpen(false)}
        checkHealth={checkHealth}
        history={history}
        removeHistory={removeHistory}
      />

      <div className="app-content flex min-h-0 min-w-0 flex-1">
        <main
          ref={mainRef}
          className="workspace-layout min-h-0 min-w-0 flex-1"
          data-theater-panel={theaterPanel ?? "closed"}
        >
          <div className="dock-canvas">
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
          </div>

          <section className="dock-prompt" id="dock-prompt" aria-label="New simulation">
            <div ref={editorRef} className="command-scroll-area">
              <PromptComposer
                submit={handleSubmit}
                status={status}
                error={error}
                clearError={clearError}
              />
              <div className="status-banner-slot">
                <StatusBanner job={displayJob} status={status} />
              </div>
            </div>
          </section>

          <section
            className="dock-inspector"
            id="dock-inspector"
            aria-label="Simulation inspector"
          >
            <div className="details-shelf">
              <div
                className="details-tabs"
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

          <NavigationRail active={activeSection} onNavigate={handleNavigate} />
          <div className="theater-dock-bar" role="group" aria-label="Theater tools">
            <button
              type="button"
              className="theater-dock-toggle"
              aria-controls="dock-prompt"
              aria-expanded={theaterPanel === "prompt"}
              onClick={() => setTheaterPanel(theaterPanel === "prompt" ? null : "prompt")}
            >
              New simulation
            </button>
            <button
              type="button"
              className="theater-dock-toggle"
              aria-controls="dock-inspector"
              aria-expanded={theaterPanel === "inspector"}
              onClick={() => setTheaterPanel(theaterPanel === "inspector" ? null : "inspector")}
            >
              Inspector
            </button>
          </div>
        </main>
      </div>

      {settingsOpen && (
        <SettingsDialog
          theme={theme}
          onThemeChange={setTheme}
          dockLayout={dockLayout}
          onDockLayoutChange={(layout) => {
            setDockLayout(layout);
            setTheaterPanel(null);
          }}
          onClose={() => setSettingsOpen(false)}
        />
      )}
    </div>
  );
}
