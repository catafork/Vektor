import { useCallback, useEffect, useRef, useState } from "react";
import { ImagePlus, LoaderCircle, Play, X } from "lucide-react";
import type { UseSimulationJobReturn } from "@/hooks/useSimulationJob";
import { DEMO_PRESETS, type EngineMode } from "@/types/api";

interface PromptComposerProps {
  submit: UseSimulationJobReturn["submit"];
  status: UseSimulationJobReturn["status"];
  error: UseSimulationJobReturn["error"];
  clearError: UseSimulationJobReturn["clearError"];
  onShowAllPresets: () => void;
}

const PRESET_LABELS: Record<string, string> = {
  projectile_motion: "3D Projectile",
  function_2d: "2D Function",
  function_plot: "2D Function",
  bst_insert: "2D BST Insert",
  nn_forward: "2D NN FWD",
};

type Category = "all" | "physics" | "mathematics" | "algorithms" | "machine-learning";

const CATEGORY_LABELS: Record<Category, string> = {
  all: "All categories",
  physics: "Physics",
  mathematics: "Mathematics",
  algorithms: "Algorithms",
  "machine-learning": "Machine Learning",
};

const PRESET_CATEGORIES: Record<string, Exclude<Category, "all">> = {
  projectile_motion: "physics",
  function_2d: "mathematics",
  function_plot: "mathematics",
  bst_insert: "algorithms",
  nn_forward: "machine-learning",
};

export default function PromptComposer({
  submit,
  status,
  error,
  clearError,
  onShowAllPresets,
}: PromptComposerProps) {
  const [prompt, setPrompt] = useState("");
  const [image, setImage] = useState<File | null>(null);
  const [previewUrl, setPreviewUrl] = useState<string | null>(null);
  const [category, setCategory] = useState<Category>("all");
  const [engineMode, setEngineMode] = useState<EngineMode>("3d");
  const [selectedPreset, setSelectedPreset] = useState<string | null>(null);
  const fileInputRef = useRef<HTMLInputElement>(null);
  const isBusy = status === "submitting" || status === "polling";
  const hasContent = prompt.trim().length > 0 || !!image;
  const visiblePresets = category === "all"
    ? DEMO_PRESETS
    : DEMO_PRESETS.filter((preset) => PRESET_CATEGORIES[preset.scene] === category);

  const selectImage = useCallback((file: File) => {
    if (!file.type.startsWith("image/")) return;
    setPreviewUrl((previousUrl) => {
      if (previousUrl) URL.revokeObjectURL(previousUrl);
      return URL.createObjectURL(file);
    });
    setImage(file);
  }, []);

  const removeImage = useCallback(() => {
    setPreviewUrl((previousUrl) => {
      if (previousUrl) URL.revokeObjectURL(previousUrl);
      return null;
    });
    setImage(null);
    if (fileInputRef.current) fileInputRef.current.value = "";
  }, []);

  useEffect(
    () => () => {
      if (previewUrl) URL.revokeObjectURL(previewUrl);
    },
    [previewUrl],
  );

  const handlePaste = useCallback(
    (event: React.ClipboardEvent<HTMLFormElement>) => {
      const item = Array.from(event.clipboardData.items).find((candidate) =>
        candidate.type.startsWith("image/"),
      );
      if (!item) return;
      event.preventDefault();
      const file = item.getAsFile();
      if (file) selectImage(file);
    },
    [selectImage],
  );

  const handleDrop = useCallback(
    (event: React.DragEvent<HTMLFormElement>) => {
      event.preventDefault();
      const file = event.dataTransfer.files[0];
      if (file) selectImage(file);
    },
    [selectImage],
  );

  const handleSubmit = async (event: React.FormEvent<HTMLFormElement>) => {
    event.preventDefault();
    if (!hasContent || isBusy) return;
    const categoryHint = category === "all" ? "" : `Category: ${CATEGORY_LABELS[category]}. `;
    const problem = prompt.trim();
    await submit({
      prompt: problem ? `${categoryHint}${problem}` : categoryHint || undefined,
      image,
      engine_mode: engineMode,
    });
  };

  return (
    <form
      onSubmit={handleSubmit}
      onDrop={handleDrop}
      onDragOver={(event) => event.preventDefault()}
      onPaste={handlePaste}
      className="problem-editor"
      aria-busy={isBusy}
    >
      <div className="category-control">
        <label htmlFor="simulation-category">Category</label>
        <select
          id="simulation-category"
          value={category}
          onChange={(event) => {
            setCategory(event.target.value as Category);
            setSelectedPreset(null);
          }}
        >
          {(Object.keys(CATEGORY_LABELS) as Category[]).map((value) => (
            <option key={value} value={value}>{CATEGORY_LABELS[value]}</option>
          ))}
        </select>
      </div>

      <div className="editor-heading">
        <h1 className="text-lg font-semibold tracking-tight text-text">New simulation</h1>
      </div>

      <div className="problem-input-group">
        <label htmlFor="simulation-prompt" className="sr-only">
          Physics or math problem
        </label>
        <textarea
          id="simulation-prompt"
          value={prompt}
          onChange={(event) => {
            setPrompt(event.target.value);
            setSelectedPreset(null);
          }}
          placeholder="Describe a problem..."
          rows={4}
          className="problem-textarea"
          disabled={isBusy}
        />
      </div>

      <button
        type="button"
        className="upload-dropzone"
        onClick={() => fileInputRef.current?.click()}
        disabled={isBusy}
        aria-label={image ? `Replace image ${image.name}` : "Choose an image or drag and drop"}
      >
        <div className="upload-description">
          <ImagePlus size={16} aria-hidden="true" />
          <span className="min-w-0 truncate">
            {image ? image.name : "Add image"}
          </span>
        </div>
        {image && <span className="upload-action-label">Replace</span>}
      </button>
      <input
        ref={fileInputRef}
        type="file"
        accept="image/png,image/jpeg,image/webp"
        className="hidden"
        tabIndex={-1}
        onChange={(event) => {
          const file = event.target.files?.[0];
          if (file) selectImage(file);
        }}
      />

      {image && previewUrl && (
        <div className="attachment-preview">
          <img
            src={previewUrl}
            alt={`Preview of ${image.name}`}
            className="size-10 shrink-0 border border-border object-cover"
          />
          <span className="min-w-0 flex-1 truncate text-xs text-muted">
            {Math.max(1, Math.round(image.size / 1024))} KB
          </span>
          <button
            type="button"
            onClick={removeImage}
            disabled={isBusy}
            className="btn-quiet size-8 shrink-0 p-0"
            aria-label="Remove attached image"
          >
            <X size={14} />
          </button>
        </div>
      )}

      {error && (
        <div
          className="editor-error"
          role="alert"
        >
          <p className="min-w-0 flex-1 break-words">{error}</p>
          <button
            type="button"
            onClick={clearError}
            className="shrink-0 rounded px-1 text-xs underline underline-offset-2 hover:no-underline"
          >
            Dismiss
          </button>
        </div>
      )}

      <div
        className="grid grid-cols-2 gap-1 rounded-lg border border-border bg-bg p-1"
        role="group"
        aria-label="Rendering engine mode"
      >
        <button
          type="button"
          onClick={() => setEngineMode("3d")}
          disabled={isBusy}
          aria-pressed={engineMode === "3d"}
          className={`rounded-md px-3 py-1.5 text-xs font-medium transition-colors ${
            engineMode === "3d"
              ? "bg-surface text-text shadow-sm border border-border"
              : "text-muted hover:text-text border border-transparent"
          }`}
        >
          3D Engine
        </button>
        <button
          type="button"
          onClick={() => setEngineMode("2d")}
          disabled={isBusy}
          aria-pressed={engineMode === "2d"}
          className={`rounded-md px-3 py-1.5 text-xs font-medium transition-colors ${
            engineMode === "2d"
              ? "bg-surface text-text shadow-sm border border-border"
              : "text-muted hover:text-text border border-transparent"
          }`}
        >
          2D (Manim)
        </button>
      </div>

      <button
        type="submit"
        disabled={isBusy || !hasContent}
        className="btn-primary create-simulation-button"
      >
        {isBusy ? (
          <>
            <LoaderCircle size={16} className="animate-spin" aria-hidden="true" />
            {status === "submitting" ? "Sending problem…" : "Rendering video…"}
          </>
        ) : (
          <>
            <Play size={15} fill="currentColor" aria-hidden="true" />
            Create simulation
          </>
        )}
      </button>

      <section className="preset-section" id="preset-library" aria-labelledby="preset-heading">
        <div className="preset-section-heading">
          <h2 id="preset-heading">Presets</h2>
          <button
            type="button"
            onClick={() => {
              setCategory("all");
              setSelectedPreset(null);
              onShowAllPresets();
            }}
            className="see-all-button"
          >
            See all
          </button>
        </div>
        <div className="preset-grid">
          {visiblePresets.map((preset) => (
            <button
              key={preset.label}
              type="button"
              onClick={() => {
                const nextMode: EngineMode =
                  preset.engine === "3d_contyer" ? "3d" : "2d";
                setPrompt(preset.prompt);
                setSelectedPreset(preset.scene);
                setCategory(PRESET_CATEGORIES[preset.scene]);
                setEngineMode(nextMode);
                removeImage();
                void submit({ prompt: preset.prompt, engine_mode: nextMode });
              }}
              disabled={isBusy}
              className={`preset-card ${selectedPreset === preset.scene ? "is-selected" : ""}`}
              title={preset.label}
            >
              <PresetIllustration scene={preset.scene} />
              <span className="preset-card-title">{PRESET_LABELS[preset.scene] ?? preset.scene.replaceAll("_", " ")}</span>
              <span className="preset-category">{CATEGORY_LABELS[PRESET_CATEGORIES[preset.scene]]}</span>
            </button>
          ))}
        </div>
      </section>
    </form>
  );
}

function PresetIllustration({ scene }: { scene: string }) {
  const sharedProps = {
    viewBox: "0 0 64 36",
    fill: "none",
    className: "preset-illustration",
    "aria-hidden": true as const,
  };

  if (scene === "projectile_motion") {
    return (
      <svg {...sharedProps}>
        <path d="M7 29H58M9 29V5" className="diagram-axis" />
        <path d="M11 26C18 8 34 5 54 22" className="diagram-line" />
        <circle cx="11" cy="26" r="2" className="diagram-point" />
      </svg>
    );
  }

  if (scene === "function_2d" || scene === "function_plot") {
    return (
      <svg {...sharedProps}>
        <path d="M7 18H58M32 4V32" className="diagram-axis" />
        <path d="M8 18C13 5 19 5 24 18S35 31 40 18 51 5 57 18" className="diagram-line" />
      </svg>
    );
  }

  if (scene === "bst_insert") {
    return (
      <svg {...sharedProps}>
        <path d="M32 9 18 22M32 9l14 13M18 22l-9 9M18 22l9 9" className="diagram-axis" />
        <circle cx="32" cy="7" r="4" className="diagram-node" />
        <circle cx="18" cy="22" r="4" className="diagram-node" />
        <circle cx="46" cy="22" r="4" className="diagram-node" />
        <circle cx="9" cy="31" r="3" className="diagram-point" />
        <circle cx="27" cy="31" r="3" className="diagram-node" />
      </svg>
    );
  }

  return (
    <svg {...sharedProps}>
      <path d="M17 8 45 8M17 18 45 18M17 28 45 28M19 8l26 10M19 18l26-10M19 18l26 10M19 28l26-10" className="diagram-axis" />
      <circle cx="15" cy="8" r="3" className="diagram-node" />
      <circle cx="15" cy="18" r="3" className="diagram-point" />
      <circle cx="15" cy="28" r="3" className="diagram-node" />
      <circle cx="48" cy="8" r="3" className="diagram-node" />
      <circle cx="48" cy="18" r="3" className="diagram-point" />
      <circle cx="48" cy="28" r="3" className="diagram-node" />
    </svg>
  );
}
