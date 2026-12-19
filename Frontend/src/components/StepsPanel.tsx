import type { Job } from "@/types/api";

interface StepsPanelProps {
  job: Job | null;
}

export default function StepsPanel({ job }: StepsPanelProps) {
  const steps = job?.steps ?? [];

  return (
    <section className="space-y-3" aria-labelledby="steps-heading">
      <div className="flex items-baseline justify-between gap-3">
        <h2 id="steps-heading" className="text-sm font-semibold text-text">
          Solution steps
        </h2>
        {steps.length > 0 && (
          <span className="shrink-0 text-xs tabular-nums text-muted">
            {steps.length} {steps.length === 1 ? "step" : "steps"}
          </span>
        )}
      </div>

      {steps.length === 0 ? (
        <div className="border-l border-border-strong py-1 pl-3">
          <p className="text-xs font-medium text-text">
            {job ? "No written breakdown for this simulation" : "Steps will appear here"}
          </p>
          <p className="mt-1 text-xs leading-5 text-muted">
            {job
              ? "The video is available even when no analytical steps are returned."
              : "Steps appear when the simulation is complete."}
          </p>
        </div>
      ) : (
        <ol className="mt-4 space-y-0">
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
                {step.replace(/^\s*\d+\.\s*/, "")}
              </p>
            </li>
          ))}
        </ol>
      )}
    </section>
  );
}
