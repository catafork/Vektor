import { lazy, memo, Suspense, useLayoutEffect, useRef, useState } from "react";
import { History, Menu, Moon, RefreshCw, Sun, X } from "lucide-react";
import type { HistoryEntry } from "@/types/api";
import type { UseSimulationJobReturn } from "@/hooks/useSimulationJob";
import VektorLogo from "@/img/VektorLogo.png";
import VektorLogoDark from "@/img/VektorLogoDark.png";

type Theme = "light" | "dark";

const HistoryDrawer = lazy(() => import("@/components/HistoryDrawer"));

interface HeaderProps {
  theme: Theme;
  onThemeChange: (theme: Theme) => void;
  onHistorySelect: (entry: HistoryEntry) => void;
  historyOpen: boolean;
  onOpenHistory: () => void;
  onCloseHistory: () => void;
  checkHealth: UseSimulationJobReturn["checkHealth"];
  history: HistoryEntry[];
  removeHistory: UseSimulationJobReturn["removeHistory"];
}

function Header({
  theme,
  onThemeChange,
  onHistorySelect,
  historyOpen,
  onOpenHistory,
  onCloseHistory,
  checkHealth,
  history,
  removeHistory,
}: HeaderProps) {
  const [mobileMenuOpen, setMobileMenuOpen] = useState(false);
  const brandLogoRef = useRef<HTMLImageElement>(null);

  useLayoutEffect(() => {
    const logo = brandLogoRef.current;
    if (!logo || window.matchMedia("(prefers-reduced-motion: reduce)").matches) return;

    const bounds = logo.getBoundingClientRect();
    const scale = Math.max(
      1.8,
      Math.min(3.2, (window.innerWidth * 0.72) / bounds.width, (window.innerHeight * 0.28) / bounds.height),
    );
    const offsetX = window.innerWidth / 2 - (bounds.left + bounds.width / 2);
    const offsetY = window.innerHeight / 2 - (bounds.top + bounds.height / 2);
    const centered = `translate(${offsetX}px, ${offsetY}px) scale(${scale})`;
    const animation = logo.animate(
      [
        { transform: centered, opacity: 0 },
        { transform: centered, opacity: 1, offset: 0.14 },
        { transform: "translate(0, 0) scale(1)", opacity: 1 },
      ],
      {
        duration: 900,
        easing: "cubic-bezier(0.22, 1, 0.36, 1)",
        fill: "both",
      },
    );

    return () => animation.cancel();
  }, []);

  return (
    <header className="app-header relative z-30 h-[60px] shrink-0 border-b border-border bg-surface">
      <div className="header-inner flex h-full flex-nowrap items-center justify-between gap-3 px-4">
        <div className="brand-lockup flex min-w-0 items-center gap-2.5">
          <img
            ref={brandLogoRef}
            src={theme === "dark" ? VektorLogoDark : VektorLogo}
            alt="Vektor"
            width={128}
            height={44}
            className="brand-logo"
          />
        </div>

        <nav className="app-header-actions flex min-w-0 shrink-0 flex-nowrap items-center gap-1" aria-label="Application">
          <button
            type="button"
            onClick={() => void checkHealth()}
            className="header-action"
            aria-label="Refresh backend status"
            title="Refresh backend status"
          >
            <RefreshCw size={15} strokeWidth={1.8} />
          </button>
          <ThemeToggle theme={theme} onThemeChange={onThemeChange} />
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
          <ThemeToggle theme={theme} onThemeChange={onThemeChange} />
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
        <Suspense
          fallback={
            <div className="history-backdrop fixed inset-0 z-50 flex justify-end bg-black/25">
              <div
                className="history-drawer flex h-full w-[min(100vw,24rem)] border-l border-border bg-surface px-5 py-4"
                role="status"
                aria-live="polite"
              >
                Loading saved simulations…
              </div>
            </div>
          }
        >
          <HistoryDrawer
            history={history}
            onClose={onCloseHistory}
            onRemove={removeHistory}
            onSelect={(entry) => {
              onHistorySelect(entry);
              onCloseHistory();
            }}
          />
        </Suspense>
      )}
    </header>
  );
}

function ThemeToggle({
  theme,
  onThemeChange,
}: {
  theme: Theme;
  onThemeChange: (theme: Theme) => void;
}) {
  const nextTheme = theme === "light" ? "dark" : "light";

  return (
    <button
      type="button"
      onClick={() => onThemeChange(nextTheme)}
      className="theme-toggle"
      aria-label="Toggle dark theme"
      aria-pressed={theme === "dark"}
      title={`Switch to ${nextTheme} theme`}
    >
      {theme === "light"
        ? <Moon size={15} strokeWidth={1.8} />
        : <Sun size={15} strokeWidth={1.8} />}
    </button>
  );
}

export default memo(Header);
