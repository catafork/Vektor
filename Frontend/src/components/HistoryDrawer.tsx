import { X } from "lucide-react";
import type { HistoryEntry } from "@/types/api";

interface HistoryDrawerProps {
  history: HistoryEntry[];
  onClose: () => void;
  onRemove: (id: string) => void;
  onSelect: (entry: HistoryEntry) => void;
}

export default function HistoryDrawer({
  history,
  onClose,
  onRemove,
  onSelect,
}: HistoryDrawerProps) {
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
