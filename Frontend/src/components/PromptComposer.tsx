import { useCallback, useRef, useState } from "react";
import { Plus, X, Image as ImageIcon } from "lucide-react";
import type { UseSimulationJobReturn } from "@/hooks/useSimulationJob";
import { DEMO_PRESETS } from "@/types/api";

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
  const fileInputRef = useRef<HTMLInputElement>(null);

  const handlePaste = useCallback(
    (e: React.ClipboardEvent<HTMLFormElement>) => {
      const items = Array.from(e.clipboardData.items);
      const fileItem = items.find((item) => item.type.startsWith("image/"));
      if (!fileItem) return;
      e.preventDefault();
      const file = fileItem.getAsFile();
      if (!file) return;
      setImage(file);
      setPreviewUrl(URL.createObjectURL(file));
    },
    [],
  );

  const handleDrop = useCallback(
    (e: React.DragEvent<HTMLFormElement>) => {
      e.preventDefault();
      const file = e.dataTransfer.files[0];
      if (!file || !file.type.startsWith("image/")) return;
      setImage(file);
      setPreviewUrl(URL.createObjectURL(file));
    },
    [],
  );

  const handleFileChange = useCallback(
    (e: React.ChangeEvent<HTMLInputElement>) => {
      const file = e.target.files?.[0] ?? null;
      if (!file) return;
      if (!file.type.startsWith("image/")) return;
      setImage(file);
      setPreviewUrl(URL.createObjectURL(file));
    },
    [],
  );

  const removeImage = useCallback(() => {
    if (previewUrl) URL.revokeObjectURL(previewUrl);
    setImage(null);
    setPreviewUrl(null);
    if (fileInputRef.current) fileInputRef.current.value = "";
  }, [previewUrl]);

  const handleSubmit = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!prompt.trim() && !image) return;
    await submit({ prompt: prompt.trim() || undefined, image });
  };

  const isDisabled = status === "submitting" || status === "polling";
  const hasContent = prompt.trim().length > 0 || !!image;

  return (
    <form
      onSubmit={handleSubmit}
      onDrop={handleDrop}
      onDragOver={(e) => e.preventDefault()}
      onPaste={handlePaste}
      className="surface p-4 sm:p-5 space-y-3"
    >
      <div className="flex flex-col sm:flex-row sm:items-start gap-3">
        <div className="flex-1 relative">
          <textarea
            value={prompt}
            onChange={(e) => setPrompt(e.target.value)}
            placeholder="Type a physics/math question or paste an image of a textbook problem…"
            rows={3}
            className="input w-full pl-9 pr-10 pb-6 resize-none disabled:opacity-60"
            disabled={isDisabled}
          />
          {image && (
            <button
              type="button"
              onClick={removeImage}
              className="absolute right-3 top-3 btn-ghost size-7 rounded hover:bg-[#1c212c] text-[#f87171] hover:text-[#fb7185] disabled:opacity-0"
              disabled={isDisabled}
              aria-label="Remove image"
            >
              <X size={14} strokeWidth={2} />
            </button>
          )}
        </div>

        <div className="flex items-end gap-2">
          <button
            type="button"
            onClick={() => fileInputRef.current?.click()}
            disabled={isDisabled}
            className="btn-ghost size-9 rounded hover:bg-[#1c212c] text-muted disabled:opacity-40"
            aria-label="Attach image"
          >
            <ImageIcon size={18} strokeWidth={1.5} />
            <input
              ref={fileInputRef}
              type="file"
              accept="image/png,image/jpeg,image/webp"
              hidden
              onChange={handleFileChange}
            />
          </button>
          <button
            type="submit"
            disabled={isDisabled || !hasContent}
            className="btn-primary disabled:opacity-50 disabled:pointer-events-none"
          >
            {status === "submitting" || status === "polling" ? (
              <>
                <span className="flex items-center gap-1.5">
                  <span className="inline-block w-3 h-3 border-2 border-current border-t-transparent rounded-full animate-spin" />
                  Analyzing…
                </span>
              </>
            ) : (
              <>
                <Plus size={16} strokeWidth={2} /> Simulate
              </>
            )}
          </button>
        </div>
      </div>

      {image && previewUrl && (
        <div className="flex items-center gap-2 bg-[#0a0b0e]/30 border border-border rounded-lg p-2">
          <img src={previewUrl} alt="attached" className="size-10 rounded object-cover border border-border" />
          <div className="flex-1 text-xs text-muted truncate">
            {image.name} ({Math.round(image.size / 1024)} KB)
          </div>
        </div>
      )}

      <div className="flex flex-wrap items-center gap-2">
        <span className="text-[10px] text-muted">
          Drag &amp; drop or paste (Ctrl+V) a textbook screenshot.
        </span>
        <div className="flex flex-wrap gap-1.5">
          {DEMO_PRESETS.map((preset) => (
            <button
              key={preset.label}
              type="button"
              onClick={() => {
                setPrompt(preset.prompt);
                removeImage();
              }}
              disabled={isDisabled}
              className="btn-ghost text-xs disabled:opacity-40 disabled:pointer-events-none hover:bg-[#1c212c]"
              title={preset.label}
            >
              <span className="hidden sm:inline">{preset.label}</span>
              <span className="sm:hidden text-[10px]">{preset.engine === "3d_contyer" ? "3D" : "2D"}</span>
            </button>
          ))}
        </div>
      </div>

      {error && (
        <div className="flex items-start gap-2 px-2 py-2 rounded bg-red-900/20 border border-red-900/30 text-[11px] text-red-400">
          <span className="flex-shrink-0 mt-0.5">⚠</span>
          <span className="leading-snug">{error}</span>
          <button
            type="button"
            onClick={clearError}
            className="ml-auto text-red-400 hover:text-red-300 underline underline-offset-2"
          >
            Dismiss
          </button>
        </div>
      )}
    </form>
  );
}
