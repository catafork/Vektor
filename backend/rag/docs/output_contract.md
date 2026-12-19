# Output Contract & Anti-Hallucination Rules

## Strict JSON Output Contract
Return ONE valid JSON object only. Never wrap JSON in markdown code fences (` ``` `) and never include prose before or after the JSON object.

## Valid Engine & Scene Keys
- `engine`: `"3d_contyer"` | `"2d_math"`
- `scene`: `"projectile_motion"` (for `3d_contyer`) or `"function_2d"`, `"bst_insert"`, `"nn_forward"` (for `2d_math`).
- `storyboard`: `null` for `3d_contyer`, required object `{ "title": string, "scene": string, "scenes": [...] }` for `2d_math`.
- `steps`: array of concise, unnumbered strings (do NOT prepend `"1. "`, `"2. "`).

## Anti-Hallucination Rules
- Never invent numerical values that contradict the user prompt or uploaded image.
- If a parameter is omitted in the prompt, use the documented default for that component.
- For ground-launched projectiles, `height` MUST be `0.0`.
