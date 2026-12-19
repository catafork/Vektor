import type { Job } from "@/types/api";

interface StepsPanelProps {
  job: Job | null;
}

export default function StepsPanel({ job }: StepsPanelProps) {
  const exp = job?.explanation;
  const rawSteps = exp?.steps?.length ? exp.steps : (job?.steps ?? []);
  const steps = rawSteps.map((s) => s.replace(/^\s*\d+\.\s*/, ""));
  const formulas = exp?.key_formulas ?? [];
  const sceneNotes = exp?.scene_notes ?? [];
  const overview = exp?.overview?.trim() ?? "";
  const takeaway = exp?.takeaway?.trim() ?? "";
  const hasAny = Boolean(overview || formulas.length || steps.length || sceneNotes.length || takeaway);

  return (
    <section className="space-y-5" aria-labelledby="explanation-heading">
      <div className="flex items-baseline justify-between gap-3 border-b border-border pb-2.5">
        <h2 id="explanation-heading" className="text-sm font-semibold text-text">
          Detailed explanation
        </h2>
        {steps.length > 0 && (
          <span className="shrink-0 text-xs tabular-nums text-muted">
            {steps.length} {steps.length === 1 ? "step" : "steps"}
          </span>
        )}
      </div>

      {!hasAny ? (
        <div className="border-l border-border-strong py-1 pl-3">
          <p className="text-xs font-medium text-text">
            {job ? "No written breakdown for this simulation" : "Explanation will appear here"}
          </p>
          <p className="mt-1 text-xs leading-5 text-muted">
            {job
              ? "The video is available even when no explanation is returned."
              : "Submit a problem or select a preset to view the full breakdown."}
          </p>
        </div>
      ) : (
        <div className="space-y-5 divide-y divide-border">
          {overview && (
            <div className="space-y-1.5">
              <h3 className="text-[11px] font-semibold uppercase tracking-wider text-muted">
                Overview
              </h3>
              <p className="text-sm leading-6 text-text">{overview}</p>
            </div>
          )}

          {formulas.length > 0 && (
            <div className="space-y-2 pt-4 first:pt-0">
              <h3 className="text-[11px] font-semibold uppercase tracking-wider text-muted">
                Key formulas &amp; rules
              </h3>
              <div className="space-y-1.5">
                {formulas.map((formula, idx) => (
                  <div
                    key={idx}
                    className="rounded border border-border bg-bg px-3 py-2 font-mono text-xs text-text [overflow-wrap:anywhere]"
                  >
                    {formula}
                  </div>
                ))}
              </div>
            </div>
          )}

          {steps.length > 0 && (
            <div className="space-y-3 pt-4 first:pt-0">
              <h3 className="text-[11px] font-semibold uppercase tracking-wider text-muted">
                Step-by-step solution
              </h3>
              <ol className="space-y-0">
                {steps.map((step, index) => (
                  <li
                    key={`${index}-${step}`}
                    className="relative flex gap-3 pb-4 last:pb-0"
                  >
                    {index < steps.length - 1 && (
                      <span
                        className="absolute bottom-0 left-[0.6875rem] top-6 w-px bg-border"
                        aria-hidden="true"
                      />
                    )}
                    <span className="z-10 flex size-[1.4rem] shrink-0 items-center justify-center rounded-full border border-border-strong bg-bg font-mono text-[10px] text-muted">
                      {index + 1}
                    </span>
                    <p className="min-w-0 pt-0.5 text-sm leading-6 text-text [overflow-wrap:anywhere]">
                      {step}
                    </p>
                  </li>
                ))}
              </ol>
            </div>
          )}

          {sceneNotes.length > 0 && (
            <div className="space-y-2 pt-4 first:pt-0">
              <h3 className="text-[11px] font-semibold uppercase tracking-wider text-muted">
                Visual / scene guide
              </h3>
              <ol className="space-y-1.5">
                {sceneNotes.map((note, idx) => (
                  <li key={idx} className="flex gap-2.5 text-sm leading-6 text-text">
                    <span className="shrink-0 font-mono text-xs text-accent">
                      {String(idx + 1).padStart(2, "0")}
                    </span>
                    <span className="[overflow-wrap:anywhere]">{note}</span>
                  </li>
                ))}
              </ol>
            </div>
          )}

          {takeaway && (
            <div className="space-y-1 pt-4 first:pt-0">
              <h3 className="text-[11px] font-semibold uppercase tracking-wider text-muted">
                Key takeaway
              </h3>
              <p className="border-l-2 border-accent pl-3 text-sm font-medium leading-6 text-text">
                {takeaway}
              </p>
            </div>
          )}
        </div>
      )}
    </section>
  );
}
