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
  const isFunction2d = job?.engine === "2d_math" && (job.scene === "function_2d" || job.scene === "function_plot");
  const isBst = job?.engine === "2d_math" && job.scene === "bst_insert";
  const isNn = job?.engine === "2d_math" && job.scene === "nn_forward";
  const isBusy = status === "submitting" || status === "polling";
  const paramsRef = useRef({ v0: 28, angle_deg: 45, height: 0, gravity: 9.8 });
  const [gravity, setGravity] = useState(paramsRef.current.gravity);
  const [v0, setV0] = useState(paramsRef.current.v0);
  const [angle, setAngle] = useState(paramsRef.current.angle_deg);
  const [height, setHeight] = useState(paramsRef.current.height);

  // 2D Function state
  const [fnX0, setFnX0] = useState(3.0);
  const [fnA, setFnA] = useState(0.0);
  const [fnB, setFnB] = useState(1.0);
  const [fnC, setFnC] = useState(-4.0);
  const [fnD, setFnD] = useState(3.0);

  // 2D BST state
  const [bstText, setBstText] = useState("50, 30, 70, 20, 40, 60, 80");
  const [bstInsertVal, setBstInsertVal] = useState("");

  // 2D NN state
  const [nnX1, setNnX1] = useState(0.8);
  const [nnX2, setNnX2] = useState(0.4);
  const [nnAct, setNnAct] = useState<"relu" | "sigmoid">("relu");
  const [nnArch, setNnArch] = useState<number[]>([2, 3, 1]);

  const initFromJob = useCallback(() => {
    if (!job?.params) return;
    if (job.scene === "projectile_motion") {
      const next = {
        v0: Number(job.params.v0 ?? 28),
        angle_deg: Number(job.params.angle_deg ?? 45),
        height: Number(job.params.height ?? 0),
        gravity: Number(job.params.gravity ?? 9.8),
      };
      paramsRef.current = next;
      setV0(next.v0);
      setAngle(next.angle_deg);
      setHeight(next.height);
      setGravity(next.gravity);
    } else if (job.scene === "function_2d" || job.scene === "function_plot") {
      setFnX0(Number(job.params.x0 ?? 3.0));
      setFnA(Number(job.params.a ?? 0.0));
      setFnB(Number(job.params.b ?? 1.0));
      setFnC(Number(job.params.c ?? -4.0));
      setFnD(Number(job.params.d ?? 3.0));
    } else if (job.scene === "bst_insert" && Array.isArray(job.params.values)) {
      setBstText(job.params.values.map((v) => Number(v)).join(", "));
    } else if (job.scene === "nn_forward") {
      if (Array.isArray(job.params.inputs)) {
        setNnX1(Number(job.params.inputs[0] ?? 0.8));
        setNnX2(Number(job.params.inputs[1] ?? 0.4));
      }
      if (Array.isArray(job.params.arch)) {
        setNnArch(job.params.arch.map((v) => Number(v)));
      }
      setNnAct(job.params.activation === "sigmoid" ? "sigmoid" : "relu");
    }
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

  if (isFunction2d) {
    return (
      <section className="space-y-4" aria-labelledby="what-if-heading">
        <div className="what-if-heading">
          <div>
            <h2 id="what-if-heading" className="text-sm font-semibold text-text">
              What-if controls
            </h2>
            <p className="mt-1 text-xs text-muted">
              Adjust f(x) = ax³ + bx² + cx + d and evaluation point x₀.
            </p>
          </div>
          <button
            type="button"
            className="btn-primary run-simulation-button"
            disabled={isBusy}
            onClick={() =>
              void render({
                engine: "2d_math",
                scene: "function_2d",
                params: { scene: "function_2d", a: fnA, b: fnB, c: fnC, d: fnD, x0: fnX0 },
                storyboard: null,
              })
            }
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
          <Slider label="Evaluation point x0" unit="" value={fnX0} min={-5} max={5} step={0.1} onChange={setFnX0} />
          <Slider label="Coeff b (x²)" unit="" value={fnB} min={-5} max={5} step={0.5} onChange={setFnB} />
          <Slider label="Coeff c (x)" unit="" value={fnC} min={-5} max={5} step={0.5} onChange={setFnC} />
          <Slider label="Constant d" unit="" value={fnD} min={-5} max={5} step={0.5} onChange={setFnD} />
        </div>
      </section>
    );
  }

  if (isBst) {
    const parseValues = (raw: string) => {
      const nums = raw
        .split(",")
        .map((s) => Number.parseInt(s.trim(), 10))
        .filter((n) => Number.isFinite(n));
      return Array.from(new Set(nums)).slice(0, 10);
    };
    const runBst = (vals: number[]) => {
      if (vals.length === 0 || isBusy) return;
      void render({
        engine: "2d_math",
        scene: "bst_insert",
        params: { scene: "bst_insert", values: vals },
        storyboard: null,
      });
    };
    return (
      <section className="space-y-4" aria-labelledby="what-if-heading">
        <div className="what-if-heading">
          <div>
            <h2 id="what-if-heading" className="text-sm font-semibold text-text">
              What-if controls
            </h2>
            <p className="mt-1 text-xs text-muted">
              Edit comma-separated integers or insert a new value.
            </p>
          </div>
          <button
            type="button"
            className="btn-primary run-simulation-button"
            disabled={isBusy}
            onClick={() => runBst(parseValues(bstText))}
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
        <div className="space-y-3">
          <div>
            <label htmlFor="bst-values" className="text-xs font-medium text-text">
              Node sequence (3–10 integers)
            </label>
            <input
              id="bst-values"
              type="text"
              value={bstText}
              onChange={(e) => setBstText(e.target.value)}
              className="input mt-1 font-mono text-xs"
              disabled={isBusy}
            />
          </div>
          <div className="flex items-end gap-2">
            <div className="flex-1">
              <label htmlFor="bst-insert-val" className="text-xs font-medium text-text">
                Insert value
              </label>
              <input
                id="bst-insert-val"
                type="number"
                value={bstInsertVal}
                onChange={(e) => setBstInsertVal(e.target.value)}
                placeholder="e.g. 45"
                className="input mt-1 font-mono text-xs"
                disabled={isBusy}
              />
            </div>
            <button
              type="button"
              disabled={isBusy || !bstInsertVal.trim()}
              onClick={() => {
                const n = Number.parseInt(bstInsertVal.trim(), 10);
                if (!Number.isFinite(n)) return;
                const next = Array.from(new Set([...parseValues(bstText), n])).slice(0, 10);
                setBstText(next.join(", "));
                setBstInsertVal("");
                runBst(next);
              }}
              className="secondary-button h-9 px-3 text-xs"
            >
              Insert value
            </button>
          </div>
        </div>
      </section>
    );
  }

  if (isNn) {
    return (
      <section className="space-y-4" aria-labelledby="what-if-heading">
        <div className="what-if-heading">
          <div>
            <h2 id="what-if-heading" className="text-sm font-semibold text-text">
              What-if controls
            </h2>
            <p className="mt-1 text-xs text-muted">
              Adjust input activations and transfer function.
            </p>
          </div>
          <button
            type="button"
            className="btn-primary run-simulation-button"
            disabled={isBusy}
            onClick={() =>
              void render({
                engine: "2d_math",
                scene: "nn_forward",
                params: {
                  scene: "nn_forward",
                  arch: nnArch,
                  inputs: [nnX1, nnX2],
                  activation: nnAct,
                },
                storyboard: null,
              })
            }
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
          <Slider label="Input x1" unit="" value={nnX1} min={-1} max={1} step={0.1} onChange={setNnX1} />
          <Slider label="Input x2" unit="" value={nnX2} min={-1} max={1} step={0.1} onChange={setNnX2} />
        </div>
        <div>
          <span className="text-xs font-medium text-text">Activation</span>
          <div className="mt-2 flex gap-2">
            {(["relu", "sigmoid"] as const).map((act) => (
              <button
                key={act}
                type="button"
                onClick={() => setNnAct(act)}
                aria-pressed={nnAct === act}
                className={`rounded-md border px-3 py-1.5 text-xs font-medium ${
                  nnAct === act
                    ? "border-accent bg-accent text-accent-ink"
                    : "border-border text-muted hover:bg-surface-elevated hover:text-text"
                }`}
              >
                {act === "relu" ? "ReLU" : "Sigmoid"}
              </button>
            ))}
          </div>
        </div>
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
