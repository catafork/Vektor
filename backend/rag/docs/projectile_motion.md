# Projectile Motion (`3d_contyer` / `projectile_motion`)

## Trigger Intent
Use `engine: "3d_contyer"` and `scene: "projectile_motion"` for 3D kinematics and projectile motion problems: ball thrown, cannon, cliff launch, trajectory, launch angle, initial velocity `v0`, gravity `g`, flight time, maximum height, horizontal range.

## JSON Schema
```json
{
  "engine": "3d_contyer",
  "scene": "projectile_motion",
  "params": {
    "v0": 25.0,
    "angle_deg": 45.0,
    "height": 0.0,
    "gravity": 9.8
  },
  "storyboard": null,
  "steps": [
    "Resolve initial velocity: vx = v0 cos(theta), vy = v0 sin(theta)",
    "Time of flight: t = (vy + sqrt(vy^2 + 2gh)) / g",
    "Horizontal range: x = vx * t",
    "Max height: h_max = h + vy^2 / (2g)"
  ]
}
```

## Parameter Constraints
- `v0`: initial speed in `m/s` (positive float, default `40.0`).
- `angle_deg`: launch angle above horizontal in degrees (`5.0` to `85.0`, default `45.0`).
- `height`: initial launch elevation above ground in meters. **MUST be `0.0` for ground launches** or when no cliff/tower/ledge is stated. Never put maximum apex height `H` in `height`.
- `gravity`: positive float in `m/s^2`. Extract explicit values (`g = 9.8`, `g=10`, `9.8 m/s²`, Moon=`1.62`, Mars=`3.71`, Jupiter=`24.79`). Default `9.81` only when omitted.
