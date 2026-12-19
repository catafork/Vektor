import { useCallback, useEffect, useMemo, useRef, useState } from "react";
import { BarChart3, Code2, LoaderCircle, Play, RotateCw, Sun, Triangle } from "lucide-react";
import type { UseSimulationJobReturn } from "@/hooks/useSimulationJob";
import type { Job } from "@/types/api";

interface WhatIfControlsProps {
  job: Job | null;
  status: UseSimulationJobReturn["status"];
  render: UseSimulationJobReturn["render"];
  setPreservedSteps: (steps: string[]) => void;
}

const PRESETS = [
  { label: "Moon", value: 1.62 },
  { label: "Mars", value: 3.71 },
  { label: "Earth", value: 9.81 },
  { label: "Jupiter", value: 24.79 },
];

const LIMITS: Record<"v0" | "angle_deg" | "height" | "gravity", [number, number]> = {
  v0: [5, 100],
  angle_deg: [5, 85],
  height: [0, 80],
  gravity: [1, 25],
};

function kinematics(params: {
  v0: number;
  angle_deg: number;
  height: number;
  gravity: number;
}) {
  const { v0, angle_deg, height, gravity } = params;
  const radians = (angle_deg * Math.PI) / 180;
  const vx = v0 * Math.cos(radians);
  const vy = v0 * Math.sin(radians);
  const discriminant = vy * vy + 2 * gravity * height;
  const flightTime = (vy + Math.sqrt(Math.max(0, discriminant))) / gravity;
  const maxHeight = height + (vy * vy) / (2 * gravity);
  return { vx, vy, flightTime, maxHeight, range: vx * flightTime };
}

export default function WhatIfControls({
  job,
  status,
  render,
  setPreservedSteps,
}: WhatIfControlsProps) {
  const isProjectile = job?.engine === "3d_contyer" && job.scene === "projectile_motion";
  const isBusy = status === "submitting" || status === "polling";
  const paramsRef = useRef({ v0: 28, angle_deg: 45, height: 12, gravity: 9.81 });
  const [gravity, setGravity] = useState(paramsRef.current.gravity);
  const [v0, setV0] = useState(paramsRef.current.v0);
  const [angle, setAngle] = useState(paramsRef.current.angle_deg);
  const [height, setHeight] = useState(paramsRef.current.height);

  const initFromJob = useCallback(() => {
    if (!job?.params) return;
    const next = {
      v0: Number(job.params.v0 ?? 28),
      angle_deg: Number(job.params.angle_deg ?? 45),
      height: Number(job.params.height ?? 12),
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

  useEffect(() => {
    if (job?.steps.length) setPreservedSteps(job.steps);
  }, [job, setPreservedSteps]);

  const runSimulation = useCallback(
    (next: typeof paramsRef.current) => {
      if (!isProjectile || isBusy) return;
      return render({
        engine: "3d_contyer",
        scene: "projectile_motion",
        params: {
          v0: next.v0,
          angle_deg: next.angle_deg,
          height: next.height,
          gravity: next.gravity,
        },
        storyboard: null,
      });
    },
    [isBusy, isProjectile, render],
  );

  const handleChange = useCallback(
    (field: keyof typeof paramsRef.current, value: number) => {
      if (!Number.isFinite(value)) return;
      const [min, max] = LIMITS[field];
      const next = { ...paramsRef.current, [field]: Math.min(max, Math.max(min, value)) };
      paramsRef.current = next;
      setV0(next.v0);
      setAngle(next.angle_deg);
      setHeight(next.height);
      setGravity(next.gravity);
    },
    [],
  );

  const math = useMemo(
    () => kinematics(paramsRef.current),
    [v0, angle, height, gravity],
  );

  if (!job) {
    return (
      <section className="space-y-3" aria-labelledby="what-if-heading">
        <h2 id="what-if-heading" className="text-sm font-semibold text-text">
          What-if controls
        </h2>
        <p className="text-xs leading-5 text-muted">
          Run a projectile simulation to adjust its parameters.
        </p>
      </section>
    );
  }

  if (isProjectile) {
    const measurements = [
      { label: "Horizontal speed", value: math.vx, unit: "m/s", icon: RotateCw },
      { label: "Vertical speed", value: math.vy, unit: "m/s", icon: Sun },
      { label: "Flight time", value: math.flightTime, unit: "s", icon: BarChart3 },
      { label: "Maximum height", value: math.maxHeight, unit: "m", icon: Triangle },
      { label: "Range", value: math.range, unit: "m", icon: Code2 },
    ];

    return (
      <section className="space-y-4" aria-labelledby="what-if-heading">
        <div className="what-if-heading">
          <div>
            <h2 id="what-if-heading" className="text-sm font-semibold text-text">
              What-if controls
            </h2>
            <p className="mt-1 text-xs text-muted">
              Adjust values, then run the simulation.
            </p>
          </div>
          <button
            type="button"
            className="btn-primary run-simulation-button"
            disabled={isBusy}
            onClick={() => void runSimulation(paramsRef.current)}
          >
            {isBusy ? (
              <>
                <LoaderCircle size={14} className="animate-spin" aria-hidden="true" />
                Rendering
              </>
            ) : (
              <>
                <Play size={14} fill="currentColor" aria-hidden="true" />
                Run
              </>
            )}
          </button>
        </div>

        <div className="grid gap-x-5 gap-y-4 sm:grid-cols-2">
          <Slider
            label="Initial speed"
            unit="m/s"
            value={v0}
            min={5}
            max={100}
            step={1}
            onChange={(value) => handleChange("v0", value)}
          />
          <Slider
            label="Launch angle"
            unit="°"
            value={angle}
            min={5}
            max={85}
            step={1}
            onChange={(value) => handleChange("angle_deg", value)}
          />
          <Slider
            label="Launch height"
            unit="m"
            value={height}
            min={0}
            max={80}
            step={1}
            onChange={(value) => handleChange("height", value)}
          />
          <div>
            <div className="mb-1.5 flex items-center justify-between gap-2">
              <label htmlFor="gravity-value" className="text-xs font-medium text-text">
                Gravity
              </label>
              <div className="parameter-number-wrap">
                <input
                  id="gravity-value"
                  type="number"
                  min="1"
                  max="25"
                  step="0.1"
                  value={gravity}
                  onChange={(event) => handleChange("gravity", event.currentTarget.valueAsNumber)}
                  className="parameter-number mono"
                />
                <span>m/s²</span>
              </div>
            </div>
            <input
              id="gravity-slider"
              type="range"
              min="1"
              max="25"
              step="0.1"
              value={gravity}
              aria-label="Gravity"
              onChange={(event) => handleChange("gravity", Number(event.target.value))}
              className="w-full accent-accent"
            />
            <div className="mt-2 flex flex-wrap gap-1">
              {PRESETS.map((preset) => (
                <button
                  key={preset.label}
                  type="button"
                  onClick={() => handleChange("gravity", preset.value)}
                  aria-pressed={Math.abs(gravity - preset.value) < 0.01}
                  className={`rounded-md border px-2 py-1 text-xs ${
                    Math.abs(gravity - preset.value) < 0.01
                      ? "border-accent bg-accent text-accent-ink"
                      : "border-border text-muted hover:bg-surface-elevated hover:text-text"
                  }`}
                >
                  {preset.label}
                </button>
              ))}
            </div>
          </div>
        </div>

        <dl className="grid grid-cols-2 gap-x-4 gap-y-3 border-t border-border pt-3 sm:grid-cols-3">
          {measurements.map(({ label, value, unit, icon: Icon }) => (
            <div key={label} className="min-w-0">
              <dt className="flex items-center gap-1.5 text-[10px] text-muted">
                <Icon size={12} strokeWidth={1.7} aria-hidden="true" />
                {label}
              </dt>
              <dd className="mono mt-1 text-sm text-text">
                {value.toFixed(2)}
                <span className="ml-1 text-[10px] text-muted">{unit}</span>
              </dd>
            </div>
          ))}
        </dl>
      </section>
    );
  }

  const params = job.params;
  const storyboardValue = params?.storyboard;
  const sceneCount =
    storyboardValue &&
    typeof storyboardValue === "object" &&
    !Array.isArray(storyboardValue) &&
    "scenes" in storyboardValue &&
    Array.isArray(storyboardValue.scenes)
      ? storyboardValue.scenes.length
      : null;

  return (
    <section className="space-y-3" aria-labelledby="storyboard-heading">
      <div className="flex items-baseline justify-between gap-3">
        <h2 id="storyboard-heading" className="text-sm font-semibold text-text">
          Storyboard
        </h2>
        <span className="text-xs text-muted">View only</span>
      </div>
      <dl className="grid gap-2 sm:grid-cols-2">
        <div>
          <dt className="text-[10px] text-muted">Engine</dt>
          <dd className="mt-0.5 text-xs text-text">
            {job.engine === "2d_math"
              ? "2D explainer"
              : job.engine === "3d_contyer"
                ? "3D physics"
                : "—"}
          </dd>
        </div>
        <div>
          <dt className="text-[10px] text-muted">Scene</dt>
          <dd className="mono mt-0.5 text-xs text-text">{job.scene ?? "—"}</dd>
        </div>
        {sceneCount !== null && (
          <div>
            <dt className="text-[10px] text-muted">Storyboard scenes</dt>
            <dd className="mono mt-0.5 text-xs text-text">{sceneCount}</dd>
          </div>
        )}
      </dl>
      {job.engine === "2d_math" && job.scene === "function_plot" && (
        <div>
          <label htmlFor="expression-preview" className="text-xs text-muted">
            Expression
          </label>
          <input
            id="expression-preview"
            type="text"
            value={String(params?.expression ?? "sin(x)")}
            className="input mt-1 font-mono text-xs"
            readOnly
          />
        </div>
      )}
    </section>
  );
}

function Slider({
  label,
  unit,
  value,
  min,
  max,
  step,
  onChange,
}: {
  label: string;
  unit: string;
  value: number;
  min: number;
  max: number;
  step: number;
  onChange: (value: number) => void;
}) {
  const id = `slider-${label.toLowerCase().replaceAll(" ", "-")}`;
  const decimals = step % 1 === 0 ? 0 : 1;

  return (
    <div className="parameter-control">
      <div className="parameter-control-heading">
        <label htmlFor={`${id}-value`}>{label}</label>
        <div className="parameter-number-wrap">
          <input
            id={`${id}-value`}
            type="number"
            min={min}
            max={max}
            step={step}
            value={value.toFixed(decimals)}
            onChange={(event) => onChange(event.currentTarget.valueAsNumber)}
            className="parameter-number mono"
          />
          <span>{unit}</span>
        </div>
      </div>
      <input
        id={id}
        type="range"
        min={min}
        max={max}
        step={step}
        value={value}
        aria-label={label}
        onChange={(event) => onChange(Number(event.target.value))}
        className="w-full accent-accent"
      />
    </div>
  );
}
