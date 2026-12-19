import { useState } from "react";
import { History, Menu, Moon, RefreshCw, Sun, X } from "lucide-react";
import type { HealthResponse, HistoryEntry } from "@/types/api";
import type { UseSimulationJobReturn } from "@/hooks/useSimulationJob";

type Theme = "light" | "dark";

interface HeaderProps {
  theme: Theme;
  onThemeChange: (theme: Theme) => void;
  onHistorySelect: (entry: HistoryEntry) => void;
  historyOpen: boolean;
  onOpenHistory: () => void;
  onCloseHistory: () => void;
  isOnline: UseSimulationJobReturn["isOnline"];
  health: HealthResponse | null;
  checkHealth: UseSimulationJobReturn["checkHealth"];
  history: HistoryEntry[];
  removeHistory: UseSimulationJobReturn["removeHistory"];
}

export default function Header({
  theme,
  onThemeChange,
  onHistorySelect,
  historyOpen,
  onOpenHistory,
  onCloseHistory,
  isOnline,
  health,
  checkHealth,
  history,
  removeHistory,
}: HeaderProps) {
  const [mobileMenuOpen, setMobileMenuOpen] = useState(false);

  const dependencyChecks = health
    ? [
        ["dotnet", health.dotnet],
        ["ffmpeg", health.ffmpeg],
        ["ffprobe", health.ffprobe],
        ["contyer_dll", health.contyer_dll],
        ["manimater_python", health.manimater_python],
      ] as const
    : [];

  return (
    <header className="app-header relative z-30 h-[60px] shrink-0 border-b border-border bg-surface">
      <div className="header-inner flex h-full flex-nowrap items-center justify-between gap-3 px-4">
        <div className="brand-lockup flex min-w-0 items-center gap-2.5">
          <svg
            width="20"
            height="20"
            viewBox="0 0 20 20"
            fill="none"
            aria-hidden="true"
            className="shrink-0"
          >
            <path
              d="M4 15L15 4M15 4H7.5M15 4V11.5"
              stroke={theme === "dark" ? "#FF6B2C" : "#D9480F"}
              strokeWidth="2.2"
              strokeLinecap="round"
              strokeLinejoin="round"
            />
          </svg>
          <span
            className="font-mono text-[15px] font-bold tracking-[0.18em] select-none"
            style={{ color: theme === "dark" ? "#F4F5F7" : "#141414" }}
          >
            VEKTOR
          </span>
        </div>

        <nav className="app-header-actions flex min-w-0 shrink-0 flex-nowrap items-center gap-1" aria-label="Application">
          <StatusPill
            online={isOnline}
            health={health}
            dependencyChecks={dependencyChecks}
          />
          <button
            type="button"
            onClick={() => void checkHealth()}
            className="header-action"
            aria-label="Refresh backend status"
            title="Refresh backend status"
          >
            <RefreshCw size={15} strokeWidth={1.8} />
          </button>
          <ThemeSwitch theme={theme} onThemeChange={onThemeChange} />
          <button
            type="button"
            onClick={onOpenHistory}
            className="header-action"
            aria-label={`Open saved simulations (${history.length})`}
            title="Saved simulations"
          >
            <History size={16} strokeWidth={1.8} />
          </button>
        </nav>

        <div className="mobile-header-actions">
          <StatusPill
            online={isOnline}
            health={health}
            dependencyChecks={dependencyChecks}
          />
          <button
            type="button"
            className="header-action mobile-menu-button"
            onClick={() => setMobileMenuOpen((open) => !open)}
            aria-label={mobileMenuOpen ? "Close quick menu" : "Open quick menu"}
            aria-expanded={mobileMenuOpen}
            aria-controls="mobile-quick-menu"
          >
            {mobileMenuOpen ? <X size={18} /> : <Menu size={18} />}
          </button>
          {mobileMenuOpen && (
            <div className="mobile-quick-menu" id="mobile-quick-menu" aria-label="Quick settings">
              <button
                type="button"
                className="quick-menu-action"
                onClick={() => {
                  void checkHealth();
                  setMobileMenuOpen(false);
                }}
              >
                <RefreshCw size={15} />
                Refresh backend
              </button>
              <div className="quick-menu-theme">
                <span>Appearance</span>
                <ThemeSwitch theme={theme} onThemeChange={onThemeChange} />
              </div>
              <button
                type="button"
                className="quick-menu-action"
                onClick={() => {
                  onOpenHistory();
                  setMobileMenuOpen(false);
                }}
              >
                <History size={15} />
                Saved simulations ({history.length})
              </button>
            </div>
          )}
        </div>
      </div>

      {historyOpen && (
        <HistoryDrawer
          history={history}
          onClose={onCloseHistory}
          onRemove={removeHistory}
          onSelect={(entry) => {
            onHistorySelect(entry);
            onCloseHistory();
          }}
        />
      )}
    </header>
  );
}

function ThemeSwitch({
  theme,
  onThemeChange,
}: {
  theme: Theme;
  onThemeChange: (theme: Theme) => void;
}) {
  return (
    <div className="theme-switch" role="group" aria-label="Color theme">
      <button
        type="button"
        onClick={() => onThemeChange("light")}
        className={`theme-option ${theme === "light" ? "is-active" : ""}`}
        aria-label="Use light theme"
        aria-pressed={theme === "light"}
        title="Light theme"
      >
        <Sun size={14} strokeWidth={1.8} />
      </button>
      <button
        type="button"
        onClick={() => onThemeChange("dark")}
        className={`theme-option ${theme === "dark" ? "is-active" : ""}`}
        aria-label="Use dark theme"
        aria-pressed={theme === "dark"}
        title="Dark theme"
      >
        <Moon size={14} strokeWidth={1.8} />
      </button>
    </div>
  );
}

function StatusPill({
  online,
  health,
  dependencyChecks,
}: {
  online: boolean | null;
  health: HealthResponse | null;
  dependencyChecks: readonly (readonly [string, boolean])[];
}) {
  if (online === null) {
    return (
      <span className="status-indicator status-connecting">
        <span className="status-dot" aria-hidden="true" />
        <span className="status-label">CONNECTING</span>
      </span>
    );
  }

  const isHealthy = online && health?.status === "ok";
  return (
    <details className="group relative">
      <summary
        aria-label={isHealthy ? "Backend online" : "Backend offline"}
        className={`status-indicator cursor-pointer list-none ${
          isHealthy ? "status-online" : "status-offline"
        }`}
      >
        <span className="status-dot" aria-hidden="true" />
        <span className="status-label">{isHealthy ? "ONLINE" : "OFFLINE"}</span>
      </summary>
      <div className="status-popover absolute right-0 top-full mt-2 w-56 border border-border bg-surface p-3">
        <p className="mb-2 text-xs font-medium text-text">Backend dependencies</p>
        {dependencyChecks.length ? (
          <ul className="space-y-1.5">
            {dependencyChecks.map(([name, ok]) => (
              <li key={name} className="flex items-center justify-between gap-3 text-xs">
                <span className="text-muted">{name}</span>
                <span className={ok ? "text-success" : "text-danger"}>
                  {ok ? "Available" : "Missing"}
                </span>
              </li>
            ))}
          </ul>
        ) : (
          <p className="text-xs leading-5 text-muted">
            Could not reach the backend. Start the server and refresh its status.
          </p>
        )}
      </div>
    </details>
  );
}

function HistoryDrawer({
  history,
  onClose,
  onRemove,
  onSelect,
}: {
  history: HistoryEntry[];
  onClose: () => void;
  onRemove: (id: string) => void;
  onSelect: (entry: HistoryEntry) => void;
}) {
  return (
    <div
      className="history-backdrop fixed inset-0 z-50 flex justify-end bg-black/25"
      role="presentation"
      onMouseDown={(event) => {
        if (event.target === event.currentTarget) onClose();
      }}
    >
      <aside
        className="history-drawer flex h-full w-[min(100vw,24rem)] flex-col border-l border-border bg-surface"
        aria-modal="true"
        role="dialog"
        aria-labelledby="history-title"
      >
        <div className="flex items-center justify-between border-b border-border px-5 py-4">
          <div>
            <h2 id="history-title" className="text-base font-semibold text-text">
              Saved simulations
            </h2>
            <p className="mt-1 text-xs text-muted">Stored in this browser</p>
          </div>
          <button
            type="button"
            onClick={onClose}
            className="btn-quiet size-8 p-0"
            aria-label="Close saved simulations"
          >
            <X size={16} />
          </button>
        </div>
        <div className="flex-1 space-y-2 overflow-y-auto p-4">
          {history.length === 0 ? (
            <div className="border border-dashed border-border-strong px-4 py-8 text-center">
              <p className="text-sm font-medium text-text">Nothing saved yet</p>
              <p className="mt-1 text-xs leading-5 text-muted">
                Completed videos appear here. Create a simulation to start a history.
              </p>
            </div>
          ) : (
            history.map((entry) => (
              <div
                key={entry.id}
                className="flex items-stretch gap-1 border border-border bg-bg"
              >
                <button
                  type="button"
                  onClick={() => onSelect(entry)}
                  className="min-w-0 flex-1 px-3 py-3 text-left hover:bg-surface-elevated"
                >
                  <span className="block truncate text-sm font-medium text-text">
                    {entry.prompt || entry.scene || "Untitled simulation"}
                  </span>
                  <span className="mt-1 block text-xs text-muted">
                    {entry.engine === "3d_contyer" ? "3D physics" : "2D explainer"}
                    {" / "}
                    {new Date(entry.created_at).toLocaleString([], {
                      dateStyle: "short",
                      timeStyle: "short",
                    })}
                  </span>
                </button>
                <button
                  type="button"
                  onClick={() => onRemove(entry.id)}
                  className="btn-quiet m-1 size-8 shrink-0 p-0"
                  aria-label={`Remove ${entry.scene || "simulation"} from saved simulations`}
                  title="Remove from saved simulations"
                >
                  <X size={14} />
                </button>
              </div>
            ))
          )}
        </div>
      </aside>
    </div>
  );
}
