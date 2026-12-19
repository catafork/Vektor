# 2D Manimator Component Catalog

## 2D Storyboard Rules & Output Contract
- Engine: `2d_math` (Manimator 2D parallel scene pipeline).
- Use ONLY component names documented in this catalog.
- Cap storyboards to 2-5 concise scenes (`scene_id`: `scene_01`..`scene_0N`, `component`, `narration_note`, `params`).
- Always include `explanation`: `{overview, key_formulas, steps, scene_notes, takeaway}`.
- Never include LaTeX-only syntax that breaks plain text if TeX is absent; `function_plot` expressions use Python-style math (`x^2 - 4*x + 3`, `sin(x)`).

## title_card
- Domain: `general`
- Purpose: Opening or section title with an optional subtitle. Use as the first scene.
- Parameters:
  - `title` (`string`, required): Main title
  - `subtitle` (`string`, optional, default=""): Short subtitle
- Example JSON: `{"component": "title_card", "params": {"title": "How a Synchronous Motor Works", "subtitle": "Rotating fields and locked rotors"}}`

## function_plot
- Domain: `general`
- Purpose: Plots y = f(x) on labelled axes. Expression may use x, pi, e; sin, cos, tan, asin, acos, atan; sinh, cosh, tanh; exp, log, ln, log10, log2, sqrt, abs, floor, ceil; and + - * / % ^ (or **).
- Parameters:
  - `expression` (`string`, required): e.g. 'sin(x)' or 'x^2/4'
  - `title` (`string`, optional, default=""): Plot title
  - `x_min` (`number`, optional, default=-6.3): Left limit of x
  - `x_max` (`number`, optional, default=6.3): Right limit of x
  - `y_min` (`number`, optional, default=-1.5): Bottom limit of y
  - `y_max` (`number`, optional, default=1.5): Top limit of y
  - `x_label` (`string`, optional, default="x"): x-axis label
  - `y_label` (`string`, optional, default="y"): y-axis label
- Example JSON: `{"component": "function_plot", "params": {"expression": "sin(x)", "title": "A sine wave", "x_label": "angle", "y_label": "value"}}`

## equation
- Domain: `general`
- Purpose: Shows one formula (LaTeX) with an optional title and a legend explaining each symbol.
- Parameters:
  - `latex` (`string`, required): LaTeX without $ delimiters, e.g. N_s = \frac{120 f}{P}
  - `title` (`string`, optional, default=""): What the formula gives, e.g. 'Synchronous speed'
  - `terms` (`string[]`, optional, default=[]): Legend lines like 'f: supply frequency (Hz)'
- Example JSON: `{"component": "equation", "params": {"latex": "N_s = \\frac{120\\,f}{P}", "title": "Synchronous speed", "terms": ["N_s: speed in rpm", "f: supply frequency in Hz", "P: number of poles"]}}`

## callout
- Domain: `general`
- Purpose: A highlighted box for one key takeaway, definition, or warning. Good as the final scene.
- Parameters:
  - `text` (`string`, required): The message, one or two sentences
  - `kind` (`string`, optional, default="takeaway", choices=['takeaway', 'definition', 'warning']): Style of the box
- Example JSON: `{"component": "callout", "params": {"text": "A synchronous motor runs at exactly the speed of the rotating field.", "kind": "takeaway"}}`

## bullet_points
- Domain: `general`
- Purpose: A heading with up to 6 key points revealed one by one. Good for lists of facts or steps.
- Parameters:
  - `heading` (`string`, required): Slide heading
  - `points` (`string[]`, required): 3-6 short points (under 70 characters each)
- Example JSON: `{"component": "bullet_points", "params": {"heading": "Main parts", "points": ["Stator carries the 3-phase winding", "Rotor carries the DC field", "Air gap links them"]}}`

## binary_search_tree
- Domain: `computer-science`
- Purpose: Binary search tree from inserted values, optionally traversed.
- Parameters:
  - `values` (`number[]`, optional): 2-8 different numbers 0-99, in insertion order
  - `traversal` (`string`, optional, default="inorder", choices=['none', 'inorder', 'preorder', 'postorder']): walk to animate
- Example JSON: `{"component": "binary_search_tree", "params": {"values": [8, 3, 10, 1, 6, 14], "traversal": "inorder"}}`

## neural_network
- Domain: `machine-learning`
- Purpose: Feed-forward neural network, layer by layer, with an optional forward pass.
- Parameters:
  - `layers` (`number[]`, optional): neurons per layer, 2-6 layers of 1-8, e.g. [3, 5, 4, 2]
  - `forward_pass` (`boolean`, optional, default=true): animate data flowing through
- Example JSON: `{"component": "neural_network", "params": {"layers": [3, 5, 4, 2], "forward_pass": true}}`

## array_sort
- Domain: `computer-science`
- Purpose: Bubble, selection or insertion sort of a short array, step by step.
- Parameters:
  - `values` (`number[]`, optional): 2-8 whole numbers 0-99, e.g. [5, 2, 8, 1, 9]
  - `algorithm` (`string`, optional, default="bubble", choices=['bubble', 'selection', 'insertion']): algorithm
- Example JSON: `{"component": "array_sort", "params": {"values": [5, 2, 8, 1, 9], "algorithm": "bubble"}}`

## binary_search
- Domain: `computer-science`
- Purpose: Binary search in a sorted array: look at the middle, discard the half that cannot hold the target, repeat. Shows why it takes about log2(n) steps.
- Parameters:
  - `values` (`number[]`, required): 3-8 whole numbers 0-99 (sorted for you), e.g. [3, 8, 15, 23, 42, 57, 71]
  - `target` (`integer`, required): the number to look for, 0-99
- Example JSON: `{"component": "binary_search", "params": {"values": [3, 8, 15, 23, 42, 57, 71], "target": 57}}`

## big_o_growth
- Domain: `computer-science`
- Purpose: Plots how the work grows with input size n for several Big-O classes (O(1), O(log n), O(n), O(n log n), O(n^2), O(2^n)), so the gap between them is obvious.
- Parameters:
  - `functions` (`string[]`, optional, default=["1", "log n", "n", "n log n", "n^2"]): 2-6 of: '1', 'log n', 'n', 'n log n', 'n^2', '2^n'
- Example JSON: `{"component": "big_o_growth", "params": {"functions": ["log n", "n", "n log n", "n^2", "2^n"]}}`

## bar_chart
- Domain: `general`
- Purpose: A simple bar chart comparing 2-8 values.
- Parameters:
  - `title` (`string`, optional, default=""): Chart title
  - `labels` (`string[]`, required): Category names
  - `values` (`number[]`, required): One number per label
  - `unit` (`string`, optional, default=""): Unit shown after each value, e.g. 'rpm'
- Example JSON: `{"component": "bar_chart", "params": {"title": "Synchronous speed at 50 Hz", "labels": ["2 poles", "4 poles", "6 poles"], "values": [3000, 1500, 1000], "unit": "rpm"}}`

## block_flow
- Domain: `general`
- Purpose: A left-to-right chain of labelled blocks joined by arrows, with a bright pulse travelling through it to show how a signal, request or piece of data moves from the first block to the last.
- Parameters:
  - `blocks` (`string[]`, required): the stages in order (2 to 6 short labels (a few words each))
  - `title` (`string`, optional, default=""): optional heading above the chain
- Example JSON: `{"component": "block_flow", "params": {"blocks": ["Sensor", "Filter", "Controller", "Motor"], "title": "How the signal flows"}}`

## flowchart
- Domain: `general`
- Purpose: A chain of 2-8 labelled boxes connected by arrows (process, signal path, cause and effect).
- Parameters:
  - `steps` (`string[]`, required): Box labels in order, under 30 characters each
  - `title` (`string`, optional, default=""): Chart title
- Example JSON: `{"component": "flowchart", "params": {"steps": ["AC supply", "Rotating field", "Rotor locks on", "Shaft torque"], "title": "How it runs"}}`

## circuit
- Domain: `electrical`
- Purpose: A closed loop circuit with 1-6 elements and animated current flow. Element format 'type:label'; types: battery, ac_source, resistor, capacitor, inductor, lamp, switch.
- Parameters:
  - `elements` (`string[]`, required): e.g. ['battery:12 V', 'resistor:R = 4 Ω', 'capacitor:C']
  - `title` (`string`, optional, default=""): Heading
- Example JSON: `{"component": "circuit", "params": {"elements": ["ac_source:230 V", "resistor:R", "inductor:L"], "title": "Series RL circuit"}}`

## synchronous_motor
- Domain: `electrical`
- Purpose: Cross-section of a synchronous motor: the rotor locks onto the rotating stator field and turns at exactly synchronous speed; a dial and torque meter show the load angle growing as load increases.
- Parameters:
  - `poles` (`integer`, optional, default=2, choices=[2, 4, 6]): Number of poles
  - `frequency_hz` (`number`, optional, default=50): Supply frequency in Hz
- Example JSON: `{"component": "synchronous_motor", "params": {"poles": 2, "frequency_hz": 50}}`

## pid_response
- Domain: `control-systems`
- Purpose: PID tuning on a plant's step response: proportional gain alone leaves an offset and ringing, integral action closes the gap, derivative action damps the overshoot.
- Parameters:
  - `plant` (`string`, optional, default="second_order", choices=['first_order', 'second_order', 'integrator']): the system being controlled
  - `kp` (`number`, optional, default=1): proportional gain, 0 to 20
  - `ki` (`number`, optional, default=1): integral gain, 0 to 20
  - `kd` (`number`, optional, default=1): derivative gain, 0 to 20
- Example JSON: `{"component": "pid_response", "params": {"plant": "second_order", "kp": 4, "ki": 2, "kd": 1.5}}`

## cpu_pipeline
- Domain: `microelectronics`
- Purpose: 5-stage CPU pipeline (IF ID EX MEM WB) as a cycle-by-cycle grid: stall bubbles labelled with their cause, forwarding arrows, and branch flushes.
- Parameters:
  - `program` (`string`, optional, default="raw_hazard", choices=['raw_hazard', 'load_use', 'independent', 'branch']): instruction sequence
  - `forwarding` (`boolean`, optional, default=true): forward results between stages instead of stalling
  - `branch_policy` (`string`, optional, default="stall", choices=['stall', 'predict_not_taken', 'predict_taken']): how branches are handled
- Example JSON: `{"component": "cpu_pipeline", "params": {"program": "raw_hazard", "forwarding": false, "branch_policy": "stall"}}`

## compare_two
- Domain: `general`
- Purpose: Two columns comparing two things side by side, each with a title and 2-5 points.
- Parameters:
  - `left_title` (`string`, required): Left column title
  - `left_points` (`string[]`, required): Left points
  - `right_title` (`string`, required): Right column title
  - `right_points` (`string[]`, required): Right points
- Example JSON: `{"component": "compare_two", "params": {"left_title": "Synchronous", "left_points": ["Constant speed", "Needs DC excitation"], "right_title": "Induction", "right_points": ["Speed drops with load", "No rotor supply"]}}`

## timeline
- Domain: `general`
- Purpose: Timeline: events in order, each a year and a short description, highlighted one by one.
- Parameters:
  - `events` (`string[]`, required): 2-8 items written 'year: description'
  - `title` (`string`, optional, default="Timeline"): title in the middle of the line
- Example JSON: `{"component": "timeline", "params": {"events": ["1879: Light bulb", "1888: AC motor", "1954: Solar cell", "1991: Lithium-ion"], "title": "Electrical milestones"}}`
