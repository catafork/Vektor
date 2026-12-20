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
    const headerLogo = brandLogoRef.current;
    const splash = document.getElementById("brand-intro");
    const splashLogo = document.getElementById(
      theme === "dark" ? "brand-intro-logo-dark" : "brand-intro-logo-light",
    );
    const revealWorkspace = () => {
      const root = document.getElementById("root");
      root?.removeAttribute("inert");
      root?.removeAttribute("aria-hidden");
      splash?.remove();
    };

    if (!splash) {
      revealWorkspace();
      return;
    }

    if (!headerLogo || !splashLogo) {
      revealWorkspace();
      return;
    }

    if (window.matchMedia("(prefers-reduced-motion: reduce)").matches) {
      revealWorkspace();
      return;
    }

    const from = splashLogo.getBoundingClientRect();
    const to = headerLogo.getBoundingClientRect();
    if (!from.width || !from.height || !to.width || !to.height) {
      revealWorkspace();
      return;
    }

    const offsetX = to.left + to.width / 2 - (from.left + from.width / 2);
    const offsetY = to.top + to.height / 2 - (from.top + from.height / 2);
    const scaleX = to.width / from.width;
    const scaleY = to.height / from.height;
    const movement = splashLogo.animate(
      [
        { transform: "translate(0, 0) scale(1)" },
        { transform: `translate(${offsetX}px, ${offsetY}px) scale(${scaleX}, ${scaleY})` },
      ],
      {
        delay: 650,
        duration: 600,
        easing: "cubic-bezier(0.22, 1, 0.36, 1)",
        fill: "both",
      },
    );
    const fade = splash.animate([{ opacity: 1 }, { opacity: 0 }], {
      delay: 1_125,
      duration: 150,
      easing: "ease-out",
      fill: "both",
    });
    fade.onfinish = revealWorkspace;

    return () => {
      movement.cancel();
      fade.cancel();
    };
  }, [theme]);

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
