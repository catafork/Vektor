import { useCallback, useEffect, useRef, useState } from "react";
import { ImagePlus, LoaderCircle, Play, X } from "lucide-react";
import type { UseSimulationJobReturn } from "@/hooks/useSimulationJob";
<<<<<<< HEAD
=======
import { DEMO_PRESETS, type EngineMode } from "@/types/api";
>>>>>>> a46c3ca9c0549dc96c4a8b713bb4452e0e36ebc2

interface PromptComposerProps {
  submit: UseSimulationJobReturn["submit"];
  status: UseSimulationJobReturn["status"];
  error: UseSimulationJobReturn["error"];
  clearError: UseSimulationJobReturn["clearError"];
}

export default function PromptComposer({
  submit,
  status,
  error,
  clearError,
}: PromptComposerProps) {
  const [prompt, setPrompt] = useState("");
  const [image, setImage] = useState<File | null>(null);
  const [previewUrl, setPreviewUrl] = useState<string | null>(null);
<<<<<<< HEAD
=======
  const [category, setCategory] = useState<Category>("all");
  const [engineMode, setEngineMode] = useState<EngineMode>("3d");
  const [selectedPreset, setSelectedPreset] = useState<string | null>(null);
>>>>>>> a46c3ca9c0549dc96c4a8b713bb4452e0e36ebc2
  const fileInputRef = useRef<HTMLInputElement>(null);
  const isBusy = status === "submitting" || status === "polling";
  const hasContent = prompt.trim().length > 0 || !!image;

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
    await submit({
      prompt: prompt.trim() || undefined,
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
          onChange={(event) => setPrompt(event.target.value)}
          placeholder="Describe a problem..."
          rows={4}
          className="problem-textarea"
          disabled={isBusy}
        />
      </div>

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

<<<<<<< HEAD
      <div className="editor-actions">
        <button
          type="button"
          className="upload-button"
          onClick={() => fileInputRef.current?.click()}
          disabled={isBusy}
          aria-label="Add image"
          title="Add image"
        >
          <ImagePlus size={16} aria-hidden="true" />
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
      </div>

=======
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
>>>>>>> a46c3ca9c0549dc96c4a8b713bb4452e0e36ebc2
    </form>
  );
}
