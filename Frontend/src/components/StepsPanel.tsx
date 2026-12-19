import type { Job } from "@/types/api";

interface StepsPanelProps {
  job: Job | null;
}

export default function StepsPanel({ job }: StepsPanelProps) {
  const steps = job?.steps ?? [];

  return (
    <section className="surface p-4 sm:p-5 space-y-3">
      <div className="flex items-center justify-between gap-2">
        <h2 className="text-sm font-semibold text-text">Analytical steps</h2>
        <span className="pill bg-[#1c212c] border border-[#374151] text-[#9ca3af] text-[10px]">
          {steps.length} step{steps.length !== 1 ? "s" : ""}
        </span>
      </div>
      {steps.length === 0 ? (
        <div className="text-center py-6 text-xs text-muted">
          No analytical breakdown available for this job.
        </div>
      ) : (
        <ol className="space-y-2">
          {steps.map((step, i) => (
            <li key={i} className="flex gap-3">
              <span className="flex-shrink-0 w-5 h-5 rounded-full bg-accent text-[#0a0b0e] text-[10px] font-bold flex items-center justify-center">
                {i + 1}
              </span>
              <p className="text-sm text-text leading-relaxed break-words">{step}</p>
            </li>
          ))}
        </ol>
      )}
    </section>
  );
}
