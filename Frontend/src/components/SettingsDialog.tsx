import { useEffect, useRef, type KeyboardEvent as ReactKeyboardEvent } from "react";
import { Moon, Sun, X } from "lucide-react";

type Theme = "light" | "dark";

interface SettingsDialogProps {
  theme: Theme;
  onThemeChange: (theme: Theme) => void;
  onClose: () => void;
}

export default function SettingsDialog({
  theme,
  onThemeChange,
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
            <p>Choose how Vektor looks on this device.</p>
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
