import { useEffect, useState } from "react";
import { Power, RefreshCw, History, X } from "lucide-react";
import { useSimulationJob } from "@/hooks/useSimulationJob";
import type { HealthResponse } from "@/types/api";

interface HeaderProps {
  onHistorySelect?: (entry: {
    id: string;
    video_url: string | null;
    engine: string | null;
    scene: string | null;
    steps: string[];
    params: Record<string, unknown> | null;
  }) => void;
}

export default function Header({ onHistorySelect }: HeaderProps) {
  const { isOnline, checkHealth, history, removeHistory } = useSimulationJob();
  const [open, setOpen] = useState(false);
  const [health, _setHealth] = useState<HealthResponse | null>(null);

  useEffect(() => {
    checkHealth();
  }, [checkHealth]);

  const depChecks: [string, boolean][] = [
    ["dotnet", health?.dotnet ?? false],
    ["ffmpeg", health?.ffmpeg ?? false],
    ["ffprobe", health?.ffprobe ?? false],
    ["contyer_dll", health?.contyer_dll ?? false],
    ["manimater_python", health?.manimater_python ?? false],
  ];

  return (
    <header className="sticky top-0 z-20 border-b border-border bg-bg/80 backdrop-blur-backdrop">
      <div className="flex items-center justify-between gap-3 px-4 py-3">
        <div className="flex items-center gap-2">
          <div className="w-7 h-7 rounded bg-accent p-[2px] flex items-center justify-center">
            <Power size={14} strokeWidth={2} color="#0a0b0e" />
          </div>
          <div>
            <h1 className="text-sm font-semibold text-text tracking-tight">Catalyst</h1>
            <p className="text-[10px] text-muted uppercase tracking-wider">
              physics &amp; math simulator
            </p>
          </div>
        </div>

        <div className="flex items-center gap-2">
          <button
            onClick={() => setOpen(!open)}
            className="btn-ghost size-8 rounded-md hover:bg-[#1c212c]"
            aria-label="History"
          >
            <History size={18} />
            <span className="sr-only">History</span>
          </button>
          <button
            onClick={checkHealth}
            className="btn-ghost size-8 rounded-md hover:bg-[#1c212c]"
            aria-label="Refresh health"
          >
            <RefreshCw size={16} />
          </button>
          <StatusPill online={isOnline} health={health} depChecks={depChecks} />
        </div>
      </div>

      {open && (
        <HistoryDrawer
          open={open}
          onClose={() => setOpen(false)}
          history={history}
          onRemove={removeHistory}
          onSelect={onHistorySelect}
        />
      )}
    </header>
  );
}

function StatusPill({
  online,
  health,
  depChecks,
}: {
  online: boolean | null;
  health: HealthResponse | null;
  depChecks: [string, boolean][];
}) {
  const [tooltip, setTooltip] = useState(false);

  if (online === null) {
    return Pill(
      "bg-[#1c212c] border border-[#374151] text-[#9ca3af] animate-pulse",
      <span className="flex items-center gap-1.5">
        <span className="w-1.5 h-1.5 rounded-full bg-muted animate-pulse" />
        <span className="text-xs">Connecting…</span>
      </span>,
    );
  }

  const ok = online && health?.status === "ok";
  return (
    <div
      className="relative group"
      onMouseEnter={() => setTooltip(true)}
      onMouseLeave={() => setTooltip(false)}
    >
      {Pill(
        ok
          ? "bg-[#166534]/10 border-[#166534]/40 text-[#4ade80]"
          : "bg-[#7f1d1d]/10 border-[#7f1d1d]/40 text-[#f87171]",
        <span className="flex items-center gap-1.5">
          <span className={`w-1.5 h-1.5 rounded-full ${ok ? "bg-[#4ade80] animate-pulse" : "bg-[#f87171]"}`} />
          <span className="text-xs font-medium">{ok ? `Online • ${health?.llm_mode}` : "Offline"}</span>
        </span>,
      )}
      {tooltip && (
        <div className="absolute top-full left-0 mt-1.5 p-2.5 bg-surface border border-border rounded shadow-lg text-[10px] text-muted whitespace-nowrap z-20">
          {depChecks.map(([name, ok]) => (
            <div key={name} className="flex items-center gap-1.5 mb-0.5 last:mb-0">
              <span className="w-1 h-1 rounded-full" style={{ backgroundColor: ok ? "#22c55e" : "#ef4444" }} />
              <span>{name}: {ok ? "ok" : "down"}</span>
            </div>
          ))}
        </div>
      )}
    </div>
  );
}

function Pill(className: string, children: React.ReactNode) {
  return (
    <span
      className={`inline-flex items-center gap-1.5 px-2.5 py-1 rounded-md text-xs font-medium border transition-colors ${className}`}
    >
      {children}
    </span>
  );
}

function HistoryDrawer({
  open,
  onClose,
  history,
  onRemove,
  onSelect,
}: {
  open: boolean;
  onClose: () => void;
  history: {
    id: string;
    prompt: string | null;
    engine: string | null;
    scene: string | null;
    video_url: string | null;
    created_at: number;
    steps: string[];
    params: Record<string, unknown> | null;
  }[];
  onRemove: (id: string) => void;
  onSelect?: (entry: { id: string; video_url: string | null; engine: string | null; scene: string | null; steps: string[]; params: Record<string, unknown> | null }) => void;
}) {
  if (!open) return null;
  return (
    <div className="fixed inset-0 z-50 flex" aria-modal="true" role="dialog">
      <div className="fixed inset-0 bg-black/60 backdrop-blur-sm" onClick={onClose} />
      <aside className="w-80 bg-surface border-l border-border flex flex-col shadow-2xl translate-x-0 transition-transform duration-200">
        <div className="flex items-center justify-between px-4 py-3 border-b border-border">
          <h2 className="text-sm font-semibold text-text">Session history</h2>
          <button onClick={onClose} className="btn-ghost size-7 rounded hover:bg-[#1c212c]">
            <X size={16} />
            <span className="sr-only">Close</span>
          </button>
        </div>
        <div className="flex-1 overflow-y-auto p-3 space-y-2">
          {history.length === 0 ? (
            <div className="text-center py-10 text-xs text-muted">No completed jobs yet.</div>
          ) : (
            history.map((entry) => (
                <button
                  key={entry.id}
                  onClick={() => {
                    onSelect?.({
                      id: entry.id,
                      video_url: entry.video_url,
                      engine: entry.engine,
                      scene: entry.scene ?? null,
                      steps: entry.steps,
                      params: entry.params,
                    });
                  }}
                  className="flex items-center justify-between gap-2 px-3 py-2 rounded-lg bg-[#0a0b0e]/40 hover:bg-[#0a0b0e]/60 text-left transition-colors group"
                >
                <div className="flex-1 min-w-0">
                  <div className="text-xs text-text truncate">{entry.prompt || "(untitled)"}</div>
                  <div className="flex items-center gap-1.5 mt-1">
                    <span className="pill bg-[#1c212c] border border-[#374151] text-[#9ca3af]">
                      {entry.engine}
                    </span>
                    <span className="text-[10px] text-muted">
                      {new Date(entry.created_at).toLocaleTimeString([], { hour: "2-digit", minute: "2-digit" })}
                    </span>
                  </div>
                </div>
                <button
                  onClick={(e) => {
                    e.stopPropagation();
                    onRemove(entry.id);
                  }}
                  className="btn-ghost size-6 rounded hover:bg-[#1c212c] opacity-0 group-hover:opacity-100"
                  aria-label="Remove"
                >
                  <X size={12} strokeWidth={2} />
                </button>
              </button>
            ))
          )}
        </div>
      </aside>
    </div>
  );
}
