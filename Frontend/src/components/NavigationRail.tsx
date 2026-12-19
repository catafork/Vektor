import { BookOpen, History, Home, Settings } from "lucide-react";

export type AppSection = "home" | "library" | "history" | "settings";

interface NavigationRailProps {
  active: AppSection;
  onNavigate: (section: AppSection) => void;
  mode: "desktop" | "mobile";
}

const ITEMS = [
  { id: "home", label: "Home", icon: Home },
  { id: "library", label: "Library", icon: BookOpen },
  { id: "history", label: "History", icon: History },
  { id: "settings", label: "Settings", icon: Settings },
] as const;

export default function NavigationRail({ active, onNavigate, mode }: NavigationRailProps) {
  return (
    <nav
      className={mode === "desktop" ? "navigation-rail" : "mobile-bottom-nav"}
      aria-label={mode === "desktop" ? "Main navigation" : "Mobile navigation"}
    >
      {ITEMS.map(({ id, label, icon: Icon }) => (
        <button
          key={id}
          type="button"
          className={`navigation-item ${active === id ? "is-active" : ""}`}
          onClick={() => onNavigate(id)}
          aria-current={active === id ? "page" : undefined}
          aria-label={label}
        >
          <Icon size={19} strokeWidth={1.8} aria-hidden="true" />
          <span>{label}</span>
        </button>
      ))}
    </nav>
  );
}
