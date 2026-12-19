import { useEffect, useRef, type KeyboardEvent as ReactKeyboardEvent } from "react";
import { Moon, Sun, X } from "lucide-react";
import {
  DEFAULT_DOCK_LAYOUT,
  DOCK_LAYOUT_OPTIONS,
  type DockLayout,
} from "@/types/dock";

type Theme = "light" | "dark";

interface SettingsDialogProps {
  theme: Theme;
  onThemeChange: (theme: Theme) => void;
  dockLayout: DockLayout;
  onDockLayoutChange: (layout: DockLayout) => void;
  onClose: () => void;
}

export default function SettingsDialog({
  theme,
  onThemeChange,
  dockLayout,
  onDockLayoutChange,
  onClose,
}: SettingsDialogProps) {
  const dialogRef = useRef<HTMLElement>(null);
  const closeButtonRef = useRef<HTMLButtonElement>(null);
  const onCloseRef = useRef(onClose);

  useEffect(() => {
    onCloseRef.current = onClose;
  }, [onClose]);

  useEffect(() => {
    const previousFocus = document.activeElement instanceof HTMLElement
      ? document.activeElement
      : null;
    closeButtonRef.current?.focus();
    const handleKeyDown = (event: KeyboardEvent) => {
      if (event.key === "Escape") onCloseRef.current();
    };
    document.addEventListener("keydown", handleKeyDown);
    return () => {
      document.removeEventListener("keydown", handleKeyDown);
      previousFocus?.focus();
    };
  }, []);

  const keepFocusInsideDialog = (event: ReactKeyboardEvent<HTMLElement>) => {
    if (event.key !== "Tab") return;
    const focusable = dialogRef.current?.querySelectorAll<HTMLElement>(
      'button:not(:disabled), [href], input:not(:disabled), select:not(:disabled), textarea:not(:disabled), [tabindex]:not([tabindex="-1"])',
    );
    if (!focusable?.length) return;
    const first = focusable[0];
    const last = focusable[focusable.length - 1];
    if (event.shiftKey && document.activeElement === first) {
      event.preventDefault();
      last.focus();
    } else if (!event.shiftKey && document.activeElement === last) {
      event.preventDefault();
      first.focus();
    }
  };

  return (
    <div
      className="settings-backdrop"
      role="presentation"
      onMouseDown={(event) => {
        if (event.target === event.currentTarget) onClose();
      }}
    >
      <section
        className="settings-dialog"
        role="dialog"
        aria-modal="true"
        aria-labelledby="settings-title"
        ref={dialogRef}
        onKeyDown={keepFocusInsideDialog}
      >
        <div className="settings-heading">
          <div>
            <h2 id="settings-title">Settings</h2>
            <p>Choose how Vektor looks and how the workspace is arranged.</p>
          </div>
          <button
            ref={closeButtonRef}
            type="button"
            className="quiet-icon-button"
            onClick={onClose}
            aria-label="Close settings"
          >
            <X size={17} />
          </button>
        </div>
        <fieldset className="dock-layout-options">
          <legend>Workspace dock layout</legend>
          <div className="dock-layout-grid" role="group" aria-label="Workspace dock layouts">
            {DOCK_LAYOUT_OPTIONS.map((option) => (
              <button
                key={option.id}
                type="button"
                className="dock-layout-card"
                aria-pressed={dockLayout === option.id}
                onClick={() => onDockLayoutChange(option.id)}
              >
                <DockLayoutPreview layout={option.id} />
                <span className="dock-layout-copy">
                  <span className="dock-layout-title">{option.title}</span>
                  <span className="dock-layout-description">{option.description}</span>
                </span>
                {dockLayout === option.id && (
                  <span className="dock-layout-active">Active</span>
                )}
              </button>
            ))}
          </div>
          <button
            type="button"
            className="reset-layout-button"
            disabled={dockLayout === DEFAULT_DOCK_LAYOUT}
            onClick={() => onDockLayoutChange(DEFAULT_DOCK_LAYOUT)}
          >
            Reset to default
          </button>
        </fieldset>
        <fieldset className="appearance-options">
          <legend>Appearance</legend>
          <button
            type="button"
            className={`appearance-option ${theme === "light" ? "is-selected" : ""}`}
            onClick={() => onThemeChange("light")}
            aria-pressed={theme === "light"}
          >
            <Sun size={18} />
            <span>Light</span>
          </button>
          <button
            type="button"
            className={`appearance-option ${theme === "dark" ? "is-selected" : ""}`}
            onClick={() => onThemeChange("dark")}
            aria-pressed={theme === "dark"}
          >
            <Moon size={18} />
            <span>Dark</span>
          </button>
        </fieldset>
        <p className="settings-note">Your preference is saved in this browser.</p>
      </section>
    </div>
  );
}

type PreviewZone = readonly [
  "canvas" | "prompt" | "inspector" | "nav" | "tools",
  number,
  number,
  number,
  number,
];

const PREVIEW_ZONES: Record<DockLayout, readonly PreviewZone[]> = {
  "canvas-prompt-rail": [
    ["canvas", 0, 0, 63, 34],
    ["prompt", 0, 36, 63, 15],
    ["inspector", 65, 0, 23, 51],
    ["nav", 0, 53, 88, 8],
  ],
  "studio-left": [
    ["prompt", 0, 0, 27, 33],
    ["inspector", 0, 35, 27, 16],
    ["nav", 0, 53, 27, 8],
    ["canvas", 29, 0, 59, 61],
  ],
  "split-telemetry": [
    ["prompt", 0, 0, 27, 51],
    ["nav", 0, 53, 27, 8],
    ["canvas", 29, 0, 59, 29],
    ["inspector", 29, 31, 59, 30],
  ],
  "theater-focus": [
    ["canvas", 0, 0, 88, 51],
    ["prompt", 5, 6, 22, 32],
    ["inspector", 63, 6, 20, 32],
    ["tools", 31, 6, 28, 8],
    ["nav", 0, 53, 88, 8],
  ],
};

function DockLayoutPreview({ layout }: { layout: DockLayout }) {
  return (
    <svg
      className="dock-layout-preview"
      viewBox="0 0 88 61"
      aria-hidden="true"
      focusable="false"
    >
      {PREVIEW_ZONES[layout].map(([zone, x, y, width, height], index) => (
        <rect
          key={`${zone}-${index}`}
          className={`dock-preview-zone dock-preview-${zone}`}
          x={x}
          y={y}
          width={width}
          height={height}
          rx="1.5"
        />
      ))}
    </svg>
  );
}
