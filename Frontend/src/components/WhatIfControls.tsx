import { useCallback, useEffect, useMemo, useRef, useState } from "react";
import { RotateCw, Sun, Triangle, BarChart3, Code2 } from "lucide-react";
import type { UseSimulationJobReturn } from "@/hooks/useSimulationJob";
import type { Job } from "@/types/api";

interface WhatIfControlsProps {
  job: Job | null;
  render: UseSimulationJobReturn["render"];
  preservedSteps: string[];
  setPreservedSteps: (steps: string[]) => void;
}

const PRESETS: { label: string; value: number }[] = [
  { label: "Moon", value: 1.62 },
  { label: "Mars", value: 3.71 },
  { label: "Earth", value: 9.81 },
  { label: "Jupiter", value: 24.79 },
];

function kinematics(params: {
  v0: number;
  angle_deg: number;
  height: number;
  gravity: number;
}) {
  const { v0, angle_deg, height, gravity } = params;
  const rad = (angle_deg * Math.PI) / 180;
  const vx = v0 * Math.cos(rad);
  const vy = v0 * Math.sin(rad);
  const g = gravity;
  const discriminant = vy * vy + 2 * g * height;
  const flightTime = (vy + Math.sqrt(Math.max(0, discriminant))) / g;
  const maxHeight = height + (vy * vy) / (2 * g);
  const range = vx * flightTime;
  return { vx, vy, flightTime, maxHeight, range };
}

export default function WhatIfControls({
  job,
  render,
  setPreservedSteps,
}: WhatIfControlsProps) {
  const isProjectile = job?.engine === "3d_contyer" && job?.scene === "projectile_motion";
  const paramsRef = useRef<{ v0: number; angle_deg: number; height: number; gravity: number }>({
    v0: 28,
    angle_deg: 45,
    height: 0,
    gravity: 9.81,
  });
  const [gravity, setGravity] = useState(paramsRef.current.gravity);
  const [v0, setV0] = useState(paramsRef.current.v0);
  const [angle, setAngle] = useState(paramsRef.current.angle_deg);
  const [height, setHeight] = useState(paramsRef.current.height);
  const debounceRef = useRef<ReturnType<typeof setTimeout> | null>(null);

  const initFromJob = useCallback(() => {
    if (!job?.params) return;
    const next = {
      v0: Number(job.params.v0 ?? 28),
      angle_deg: Number(job.params.angle_deg ?? 45),
      height: Number(job.params.height ?? 0),
      gravity: Number(job.params.gravity ?? 9.81),
    };
    paramsRef.current = next;
    setV0(next.v0);
    setAngle(next.angle_deg);
    setHeight(next.height);
    setGravity(next.gravity);
  }, [job]);

  useEffect(() => {
    initFromJob();
  }, [initFromJob]);

  // Preserve analytical steps from the last /generate job when /render returns [].
  useEffect(() => {
    if (job?.steps && job.steps.length > 0) {
      setPreservedSteps(job.steps);
    }
  }, [job, setPreservedSteps]);

  const triggerRender = useCallback(
    (next: { v0: number; angle_deg: number; height: number; gravity: number }) => {
      if (!isProjectile) return;
      const body = {
        engine: "3d_contyer" as const,
        scene: "projectile_motion",
        params: {
          v0: next.v0,
          angle_deg: next.angle_deg,
          height: next.height,
          gravity: next.gravity,
        },
        storyboard: null,
      };
      render(body).catch(() => {
        // Stale requests are aborted by the hook; expected during rapid drags.
      });
    },
    [isProjectile, render],
  );

  const schedule = useCallback(
    (next: { v0: number; angle_deg: number; height: number; gravity: number }) => {
      if (debounceRef.current) clearTimeout(debounceRef.current);
      debounceRef.current = setTimeout(() => {
        triggerRender(next);
      }, 350);
    },
    [triggerRender],
  );

  const handleChange = useCallback(
    (field: keyof typeof paramsRef.current, value: number) => {
      paramsRef.current = { ...paramsRef.current, [field]: value };
      setV0(field === "v0" ? value : paramsRef.current.v0);
      setAngle(field === "angle_deg" ? value : paramsRef.current.angle_deg);
      setHeight(field === "height" ? value : paramsRef.current.height);
      setGravity(field === "gravity" ? value : paramsRef.current.gravity);
      schedule(paramsRef.current);
    },
    [schedule],
  );

  const math = useMemo(() => kinematics(paramsRef.current), [v0, angle, height, gravity]);

  if (isProjectile) {
    return (
      <section className="surface p-4 sm:p-5 space-y-3">
        <div className="flex items-center justify-between gap-2">
          <h2 className="text-sm font-semibold text-text flex items-center gap-2">
            <Triangle size={16} strokeWidth={1.5} />
            What-If controls
          </h2>
          <span className="pill bg-[#1c212c] border border-[#374151] text-[#9ca3af] text-[10px]">
            Debounced 350 ms
          </span>
        </div>
        <div className="grid gap-3 sm:grid-cols-2 lg:grid-cols-4">
          {slider("Initial velocity (v0)", "m/s", v0, 5, 100, 1, (v) => handleChange("v0", v))}
          {slider("Launch angle", "°", angle, 5, 85, 1, (v) => handleChange("angle_deg", v))}
          {slider("Launch height", "m", height, 0, 80, 1, (v) => handleChange("height", v))}
          <div className="col-span-full sm:col-span-2">
            <div className="flex items-end gap-2">
              <label className="text-xs text-muted">Gravity</label>
              <div className="flex-1">
                <input
                  type="range"
                  min="1"
                  max="25"
                  step="0.1"
                  value={gravity}
                  onChange={(e) => handleChange("gravity", parseFloat(e.target.value))}
                  className="w-full accent-accent"
                />
              </div>
              <span className="text-xs font-mono text-text">{gravity.toFixed(1)} m/s²</span>
            </div>
            <div className="flex flex-wrap gap-1 mt-2">
              {PRESETS.map((p) => {
                const active = Math.abs(gravity - p.value) < 0.01;
                const gravityClass = active
                  ? "bg-accent text-bg border-transparent"
                  : "bg-[#1c212c] border-[#374151] text-[#9ca3af] hover:text-text";
                return (
                  <button
                    key={p.label}
                    onClick={() => handleChange("gravity", p.value)}
                    className={`px-2 py-1 rounded text-[10px] font-medium border transition-colors ${gravityClass}`}
                  >
                    {p.label}
                  </button>
                );
              })}
            </div>
          </div>
        </div>

        <div className="border-t border-border pt-3 mt-2 flex gap-4 overflow-x-auto pb-2 no-scrollbar">
          {[
            { label: "vx", value: math.vx, unit: "m/s", icon: <RotateCw size={12} strokeWidth={1.5} /> },
            { label: "vy", value: math.vy, unit: "m/s", icon: <Sun size={12} strokeWidth={1.5} /> },
            { label: "Flight time", value: math.flightTime, unit: "s", icon: <BarChart3 size={12} strokeWidth={1.5} /> },
            { label: "Max height", value: math.maxHeight, unit: "m", icon: <Triangle size={12} strokeWidth={1.5} /> },
            { label: "Range", value: math.range, unit: "m", icon: <Code2 size={12} strokeWidth={1.5} /> },
          ].map((m) => (
            <div key={m.label} className="flex flex-col items-center gap-1 min-w-[72px]">
              <span className="text-[10px] text-muted">{m.label}</span>
              <span className="text-sm font-mono text-text">{m.value.toFixed(2)}</span>
              <span className="text-[10px] text-muted">{m.unit}</span>
            </div>
          ))}
        </div>
        <p className="text-[10px] text-muted">
          Live kinematics computed client-side from sliders; video re-renders via POST /render.
        </p>
      </section>
    );
  }

  // 2d_math read-only summary
  const storyboard = job?.params?.storyboard ?? null;
  return (
    <section className="surface p-4 sm:p-5 space-y-3">
      <div className="flex items-center justify-between gap-2">
        <h2 className="text-sm font-semibold text-text flex items-center gap-2">
          <Code2 size={16} strokeWidth={1.5} />
          Active storyboard
        </h2>
        <span className="pill bg-[#1c212c] border border-[#374151] text-[#9ca3af] text-[10px]">
          Read-only
        </span>
      </div>
      <div className="text-xs text-muted space-y-1">
        <div className="flex justify-between">
          <span>Engine</span>
          <span className="text-text">{job?.engine ?? "—"}</span>
        </div>
        <div className="flex justify-between">
          <span>Scene</span>
          <span className="text-text">{job?.scene ?? "—"}</span>
        </div>
        {storyboard && (
          <div className="flex justify-between">
            <span>Scenes</span>
            <span className="text-text">Array</span>
          </div>
        )}
      </div>
      {job?.engine === "2d_math" && job?.scene === "function_plot" && (
        <div className="pt-2 border-t border-border">
          <label className="text-xs text-muted block mb-1.5">Expression</label>
          <div className="relative">
            <input
              type="text"
              defaultValue={String(job.params?.expression ?? "sin(x)")}
              className="input w-full text-sm font-mono"
              readOnly
            />
            <button
              type="button"
              disabled
              className="absolute right-2 top-2 btn-ghost size-7 rounded text-xs disabled:opacity-40"
            >
              Re-render
            </button>
          </div>
          <p className="text-[10px] text-muted mt-1">
            Expression editing and re-render come through the same POST /render endpoint.
          </p>
        </div>
      )}
    </section>
  );
}

function slider(
  label: string,
  unit: string,
  value: number,
  min: number,
  max: number,
  step: number,
  onChange: (v: number) => void,
) {
  const decimals = step % 1 === 0 ? 0 : 1;
  const valueText = value.toFixed(decimals);
  return (
    <div className="flex flex-col gap-1.5">
      <div className="flex justify-between">
        <label className="text-xs text-muted">{label}</label>
        <span className="text-xs font-mono text-text">{valueText} {unit}</span>
      </div>
      <input
        type="range"
        min={min}
        max={max}
        step={step}
        value={value}
        onChange={(e) => onChange(parseFloat(e.target.value))}
        className="w-full accent-accent"
      />
    </div>
  );
}
