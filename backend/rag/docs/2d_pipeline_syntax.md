# 2D Pipeline (Manimator) Component & Syntax Reference

## Core Storyboard Syntax Rules
- Output ONE raw valid JSON object: {"title": string, "scenes": [{"component": string, "params": object, "narration": string}]}
- Use ONLY component names and parameter keys documented in this reference.
- Cap scenes to 2-6 concise scenes; strings <= 300 chars; lists <= 8 items.
- Required parameters must be present; optional choices must match exactly.

## bar_chart
- Domain: `general`
- Description: A simple bar chart comparing 2-8 values.
- Parameters:
  - `title` (`string`, optional, default=""): Chart title
  - `labels` (`string[]`, required*): Category names
  - `values` (`number[]`, required*): One number per label
  - `unit` (`string`, optional, default=""): Unit shown after each value, e.g. 'rpm'
- Example: `{"component": "bar_chart", "params": {"title": "Synchronous speed at 50 Hz", "labels": ["2 poles", "4 poles", "6 poles"], "values": [3000, 1500, 1000], "unit": "rpm"}}`

## block_flow
- Domain: `general`
- Description: A left-to-right chain of labelled blocks joined by arrows, with a bright pulse travelling through it to show how a signal, request or piece of data moves from the first block to the last.
- Parameters:
  - `blocks` (`string[]`, required*): the stages in order (2 to 6 short labels (a few words each))
  - `title` (`string`, optional, default=""): optional heading above the chain
- Example: `{"component": "block_flow", "params": {"blocks": ["Sensor", "Filter", "Controller", "Motor"], "title": "How the signal flows"}}`

## bullet_points
- Domain: `general`
- Description: A heading with up to 6 key points revealed one by one. Good for lists of facts or steps.
- Parameters:
  - `heading` (`string`, required*): Slide heading
  - `points` (`string[]`, required*): 3-6 short points (under 70 characters each)
- Example: `{"component": "bullet_points", "params": {"heading": "Main parts", "points": ["Stator carries the 3-phase winding", "Rotor carries the DC field", "Air gap links them"]}}`

## callout
- Domain: `general`
- Description: A highlighted box for one key takeaway, definition, or warning. Good as the final scene.
- Parameters:
  - `text` (`string`, required*): The message, one or two sentences
  - `kind` (`string`, optional, default="takeaway", choices=['takeaway', 'definition', 'warning']): Style of the box
- Example: `{"component": "callout", "params": {"text": "A synchronous motor runs at exactly the speed of the rotating field.", "kind": "takeaway"}}`

## compare_two
- Domain: `general`
- Description: Two columns comparing two things side by side, each with a title and 2-5 points.
- Parameters:
  - `left_title` (`string`, required*): Left column title
  - `left_points` (`string[]`, required*): Left points
  - `right_title` (`string`, required*): Right column title
  - `right_points` (`string[]`, required*): Right points
- Example: `{"component": "compare_two", "params": {"left_title": "Synchronous", "left_points": ["Constant speed", "Needs DC excitation"], "right_title": "Induction", "right_points": ["Speed drops with load", "No rotor supply"]}}`

## concept_map
- Domain: `general`
- Description: Concept map: a central idea with branches and sub-ideas spreading both ways.
- Parameters:
  - `center` (`string`, required*): the central idea
  - `branches` (`string[]`, required*): 2-6 items written 'Branch: sub, sub' (up to 4 subs each)
- Example: `{"component": "concept_map", "params": {"center": "Renewable energy", "branches": ["Solar: panels, farms", "Wind: onshore, offshore", "Hydro: dams", "Storage: batteries"]}}`

## equation
- Domain: `general`
- Description: Shows one formula (LaTeX) with an optional title and a legend explaining each symbol.
- Parameters:
  - `latex` (`string`, required*): LaTeX without $ delimiters, e.g. N_s = \frac{120 f}{P}
  - `title` (`string`, optional, default=""): What the formula gives, e.g. 'Synchronous speed'
  - `terms` (`string[]`, optional, default=[]): Legend lines like 'f: supply frequency (Hz)'
- Example: `{"component": "equation", "params": {"latex": "N_s = \\frac{120\\,f}{P}", "title": "Synchronous speed", "terms": ["N_s: speed in rpm", "f: supply frequency in Hz", "P: number of poles"]}}`

## flowchart
- Domain: `general`
- Description: A chain of 2-8 labelled boxes connected by arrows (process, signal path, cause and effect).
- Parameters:
  - `steps` (`string[]`, required*): Box labels in order, under 30 characters each
  - `title` (`string`, optional, default=""): Chart title
- Example: `{"component": "flowchart", "params": {"steps": ["AC supply", "Rotating field", "Rotor locks on", "Shaft torque"], "title": "How it runs"}}`

## focus_ring
- Domain: `general`
- Description: A pulsing ring drawn round one idea in a row to say 'look here', optionally moving on to a second one.
- Parameters:
  - `items` (`string[]`, required*): the ideas shown side by side (2 to 6 short labels (a few words each))
  - `focus` (`integer`, optional, default=0): which item to ring first, counting from 0
  - `then` (`integer`, optional, default=-1): optional second item to move the ring to, counting from 0; -1 for none
  - `title` (`string`, optional, default=""): optional heading above the row
- Example: `{"component": "focus_ring", "params": {"items": ["Request", "Cache", "Database"], "focus": 1, "then": 2, "title": ""}}`

## function_plot
- Domain: `general`
- Description: Plots y = f(x) on labelled axes. Expression may use x, pi, e; sin, cos, tan, asin, acos, atan; sinh, cosh, tanh; exp, log, ln, log10, log2, sqrt, abs, floor, ceil; and + - * / % ^ (or **).
- Parameters:
  - `expression` (`string`, required*): e.g. 'sin(x)' or 'x^2/4'
  - `title` (`string`, optional, default=""): Plot title
  - `x_min` (`number`, optional, default=-6.3): Left limit of x
  - `x_max` (`number`, optional, default=6.3): Right limit of x
  - `y_min` (`number`, optional, default=-1.5): Bottom limit of y
  - `y_max` (`number`, optional, default=1.5): Top limit of y
  - `x_label` (`string`, optional, default="x"): x-axis label
  - `y_label` (`string`, optional, default="y"): y-axis label
- Example: `{"component": "function_plot", "params": {"expression": "sin(x)", "title": "A sine wave", "x_label": "angle", "y_label": "value"}}`

## hierarchy_tree
- Domain: `general`
- Description: Hierarchy tree (org chart or taxonomy): a root with parents and children below it.
- Parameters:
  - `center` (`string`, required*): the root of the tree
  - `branches` (`string[]`, required*): 2-6 items written 'Branch: sub, sub' (up to 4 subs each)
- Example: `{"component": "hierarchy_tree", "params": {"center": "Renewable energy", "branches": ["Solar: panels, farms", "Wind: onshore, offshore", "Hydro: dams", "Storage: batteries"]}}`

## spotlight
- Domain: `general`
- Description: Stage-light focus: a row of ideas appears, then everything dims except the one the narration is about, then the lights come back up. Good for 'of all these, this is the one that matters'.
- Parameters:
  - `items` (`string[]`, required*): the ideas shown side by side (2 to 6 short labels (a few words each))
  - `focus` (`integer`, optional, default=0): which item to light up, counting from 0
  - `title` (`string`, optional, default=""): optional heading above the row
- Example: `{"component": "spotlight", "params": {"items": ["Input", "Hidden layer", "Output"], "focus": 1, "title": "Where the learning happens"}}`

## timeline
- Domain: `general`
- Description: Timeline: events in order, each a year and a short description, highlighted one by one.
- Parameters:
  - `events` (`string[]`, required*): 2-8 items written 'year: description'
  - `title` (`string`, optional, default="Timeline"): title in the middle of the line
- Example: `{"component": "timeline", "params": {"events": ["1879: Light bulb", "1888: AC motor", "1954: Solar cell", "1991: Lithium-ion"], "title": "Electrical milestones"}}`

## title_card
- Domain: `general`
- Description: Opening or section title with an optional subtitle. Use as the first scene.
- Parameters:
  - `title` (`string`, required*): Main title
  - `subtitle` (`string`, optional, default=""): Short subtitle
- Example: `{"component": "title_card", "params": {"title": "How a Synchronous Motor Works", "subtitle": "Rotating fields and locked rotors"}}`

## bohr_atom
- Domain: `chemistry`
- Description: Bohr model of an atom (H to Ar): nucleus and orbiting electron shells, counts labelled.
- Parameters:
  - `element` (`string`, optional, default="Na"): symbol, H to Ar
- Example: `{"component": "bohr_atom", "params": {"element": "Na"}}`

## chemical_equation
- Domain: `chemistry`
- Description: A chemical equation with atom counts per element, showing whether it is balanced.
- Parameters:
  - `equation` (`string`, optional): e.g. '2H2 + O2 -> 2H2O'
- Example: `{"component": "chemical_equation", "params": {"equation": "2H2 + O2 -> 2H2O"}}`

## molecule_structure
- Domain: `chemistry`
- Description: Skeletal structure of a small organic molecule.
- Parameters:
  - `molecule` (`string`, optional, default="ethanol", choices=['methanol', 'ethanol', 'acetic acid', 'acetone', 'ethene', 'ethyne', 'benzene', 'cyclohexane', 'glycine']): molecule
- Example: `{"component": "molecule_structure", "params": {"molecule": "ethanol"}}`

## array_sort
- Domain: `computer-science`
- Description: Bubble, selection or insertion sort of a short array, step by step.
- Parameters:
  - `values` (`number[]`, optional): 2-8 whole numbers 0-99, e.g. [5, 2, 8, 1, 9]
  - `algorithm` (`string`, optional, default="bubble", choices=['bubble', 'selection', 'insertion']): algorithm
- Example: `{"component": "array_sort", "params": {"values": [5, 2, 8, 1, 9], "algorithm": "bubble"}}`

## big_o_growth
- Domain: `computer-science`
- Description: Plots how the work grows with input size n for several Big-O classes (O(1), O(log n), O(n), O(n log n), O(n^2), O(2^n)), so the gap between them is obvious.
- Parameters:
  - `functions` (`string[]`, optional, default=["1", "log n", "n", "n log n", "n^2"]): 2-6 of: '1', 'log n', 'n', 'n log n', 'n^2', '2^n'
- Example: `{"component": "big_o_growth", "params": {"functions": ["log n", "n", "n log n", "n^2", "2^n"]}}`

## binary_heap
- Domain: `computer-science`
- Description: Visualize a min-heap or max-heap built by insertion, then remove the root using sift-down. Shows the heap tree and matching array with comparisons highlighted.
- Parameters:
  - `values` (`number[]`, optional, default=[10, 20, 15, 5, 8]): Numbers to insert in order (up to 8); duplicates and negatives are supported
  - `extract_count` (`integer`, optional, default=2): Number of roots to extract after insertion; values above heap size are clamped
  - `kind` (`string`, optional, default="min", choices=['min', 'max']): Heap ordering
- Example: `{"component": "binary_heap", "params": {"values": [10, 20, 15, 5, 8], "extract_count": 2, "kind": "min"}}`

## binary_representation
- Domain: `computer-science`
- Description: Shows how a number from 0 to 255 is written in binary: eight bits with place values 128 to 1, deciding each bit by subtraction, then adding the lit places back up.
- Parameters:
  - `value` (`integer`, required*): a whole number from 0 to 255
- Example: `{"component": "binary_representation", "params": {"value": 170}}`

## binary_search
- Domain: `computer-science`
- Description: Binary search in a sorted array: look at the middle, discard the half that cannot hold the target, repeat. Shows why it takes about log2(n) steps.
- Parameters:
  - `values` (`number[]`, required*): 3-8 whole numbers 0-99 (sorted for you), e.g. [3, 8, 15, 23, 42, 57, 71]
  - `target` (`integer`, required*): the number to look for, 0-99
- Example: `{"component": "binary_search", "params": {"values": [3, 8, 15, 23, 42, 57, 71], "target": 57}}`

## binary_search_tree
- Domain: `computer-science`
- Description: Binary search tree from inserted values, optionally traversed.
- Parameters:
  - `values` (`number[]`, optional): 2-8 different numbers 0-99, in insertion order
  - `traversal` (`string`, optional, default="inorder", choices=['none', 'inorder', 'preorder', 'postorder']): walk to animate
- Example: `{"component": "binary_search_tree", "params": {"values": [8, 3, 10, 1, 6, 14], "traversal": "inorder"}}`

## dp_table
- Domain: `computer-science`
- Description: Dynamic programming on the longest common subsequence of two short words: the table is filled cell by cell from smaller sub-problems, then traced back to read the answer.
- Parameters:
  - `a` (`string`, required*): first word, 2-6 letters, e.g. 'ABCBD'
  - `b` (`string`, required*): second word, 2-6 letters, e.g. 'BDCAB'
- Example: `{"component": "dp_table", "params": {"a": "ABCBD", "b": "BDCAB"}}`

## file_tree
- Domain: `computer-science`
- Description: Folder and file tree of a project, with chosen files highlighted in turn.
- Parameters:
  - `paths` (`string[]`, required*): 2-8 file paths such as 'src/main.py'
  - `highlight` (`string[]`, optional): up to 4 of those paths (folders or files) to point out
- Example: `{"component": "file_tree", "params": {"paths": ["src/main.py", "src/utils/helpers.py", "README.md", "tests/test_main.py"], "highlight": ["src/main.py", "tests"]}}`

## graph_traversal
- Domain: `computer-science`
- Description: BFS or DFS on a small undirected graph, showing the visit order.
- Parameters:
  - `edges` (`string[]`, optional): 1-8 edges like 'A-B'
  - `start` (`string`, optional, default="A"): start node
  - `algorithm` (`string`, optional, default="bfs", choices=['bfs', 'dfs']): search strategy
- Example: `{"component": "graph_traversal", "params": {"edges": ["A-B", "A-C", "B-D", "C-D", "D-E"], "start": "A", "algorithm": "bfs"}}`

## hash_table
- Domain: `computer-science`
- Description: Hash table with chaining: each key is hashed to a bucket (sum of character codes mod table size) and collisions form a chain. Shows O(1) lookup and what a collision is.
- Parameters:
  - `keys` (`string[]`, required*): 2-6 short keys (1-10 ASCII characters), e.g. ['cat', 'dog', 'bee', 'ant']
  - `size` (`integer`, optional, default=5, choices=[4, 5, 6, 7, 8]): number of buckets, 4-8
- Example: `{"component": "hash_table", "params": {"keys": ["cat", "dog", "act", "bee"], "size": 5}}`

## linked_list_reverse
- Domain: `computer-science`
- Description: Reverses a singly linked list in place with the prev / curr / next pointers, flipping one arrow per step.
- Parameters:
  - `values` (`string[]`, required*): 3-6 short node values (1-4 characters), e.g. ['1', '2', '3', '4']
- Example: `{"component": "linked_list_reverse", "params": {"values": ["1", "2", "3", "4"]}}`

## queue_operations
- Domain: `computer-science`
- Description: A queue of capacity 5 starting with 1, 2, 3: enqueue at the back, dequeue from the front (first in, first out).
- Parameters:
  - `operations` (`string[]`, required*): up to 8 steps: 'enqueue 4' or 'dequeue' (never more than 5 items, never empty)
- Example: `{"component": "queue_operations", "params": {"operations": ["enqueue 4", "dequeue", "dequeue", "enqueue 5"]}}`

## recursion_tree
- Domain: `computer-science`
- Description: Call tree of the naive recursive Fibonacci fib(n): the tree is built level by level, then the repeated sub-calls are highlighted to show why plain recursion is wasteful (and why memoization helps).
- Parameters:
  - `n` (`integer`, optional, default=5, choices=[2, 3, 4, 5]): which Fibonacci number to compute, 2-5
- Example: `{"component": "recursion_tree", "params": {"n": 5}}`

## sequence_diagram
- Domain: `computer-science`
- Description: Sequence diagram: 2-5 participants with lifelines and up to 8 messages in order (requests solid, replies dashed). For TCP handshakes, HTTP requests, login flows, API calls.
- Parameters:
  - `actors` (`string[]`, required*): 2-5 participant names, left to right, e.g. ['Client', 'Server']
  - `messages` (`string[]`, required*): up to 8 messages: 'Client->Server: SYN' for a request, 'Server-->Client: SYN-ACK' (two dashes) for a reply
  - `title` (`string`, optional, default=""): Heading
- Example: `{"component": "sequence_diagram", "params": {"actors": ["Client", "Server"], "messages": ["Client->Server: SYN", "Server-->Client: SYN-ACK", "Client->Server: ACK"], "title": "TCP three-way handshake"}}`

## stack_operations
- Domain: `computer-science`
- Description: A stack (LIFO) as values are pushed on and popped off.
- Parameters:
  - `operations` (`string[]`, optional): 1-8 of 'push N' or 'pop'
- Example: `{"component": "stack_operations", "params": {"operations": ["push 3", "push 7", "push 1", "pop", "pop"]}}`

## block_diagram
- Domain: `control-systems`
- Description: Control block diagrams: a feedback loop with signal pulses, a PID controller's three parallel paths, a state-space diagram, or a cascade with a summing junction and live scopes.
- Parameters:
  - `preset` (`string`, optional, default="feedback", choices=['feedback', 'pid', 'state_space', 'cascade']): which diagram
  - `show_scopes` (`boolean`, optional, default=true): animate signals through the cascade diagram
- Example: `{"component": "block_diagram", "params": {"preset": "feedback", "show_scopes": true}}`

## bode_plot
- Domain: `control-systems`
- Description: Bode plot (magnitude and phase against frequency) with straight-line asymptotes, a frequency sweep, and the gain and phase margins.
- Parameters:
  - `poles` (`number[]`, optional, default=[0, 0, -1, 0, -2, 0]): poles as pairs real, imaginary, real, imaginary (up to 4 values); [-1, 0] is the single pole at -1
  - `zeros` (`number[]`, optional, default=[]): zeros as pairs real, imaginary, real, imaginary (up to 4 values); [-1, 0] is the single pole at -1
  - `gain` (`number`, optional, default=1): loop gain
  - `asymptotes` (`boolean`, optional, default=true): draw the straight-line approximation
- Example: `{"component": "bode_plot", "params": {"poles": [0, 0, -1, 0, -2, 0], "zeros": [], "gain": 10, "asymptotes": true}}`

## nyquist_plot
- Domain: `control-systems`
- Description: Nyquist plot of a loop transfer function traced around the critical point minus one, with its mirror image and the encirclement count that decides stability.
- Parameters:
  - `poles` (`number[]`, optional, default=[0, 0, -1, 0, -2, 0]): poles as pairs real, imaginary, real, imaginary (up to 4 values); [-1, 0] is the single pole at -1
  - `zeros` (`number[]`, optional, default=[]): zeros as pairs real, imaginary, real, imaginary (up to 4 values); [-1, 0] is the single pole at -1
  - `gain` (`number`, optional, default=1): loop gain
- Example: `{"component": "nyquist_plot", "params": {"poles": [0, 0, -1, 0, -2, 0], "zeros": [], "gain": 10}}`

## pid_response
- Domain: `control-systems`
- Description: PID tuning on a plant's step response: proportional gain alone leaves an offset and ringing, integral action closes the gap, derivative action damps the overshoot.
- Parameters:
  - `plant` (`string`, optional, default="second_order", choices=['first_order', 'second_order', 'integrator']): the system being controlled
  - `kp` (`number`, optional, default=1): proportional gain, 0 to 20
  - `ki` (`number`, optional, default=1): integral gain, 0 to 20
  - `kd` (`number`, optional, default=1): derivative gain, 0 to 20
- Example: `{"component": "pid_response", "params": {"plant": "second_order", "kp": 4, "ki": 2, "kd": 1.5}}`

## pole_zero_map
- Domain: `control-systems`
- Description: Pole-zero map in the s-plane (stable on the left) or the z-plane (stable inside the unit circle), with a pole sliding to show how stability changes.
- Parameters:
  - `poles` (`number[]`, optional, default=[-0.5, 2, -0.5, -2, -3, 0]): poles as pairs real, imaginary, real, imaginary (up to 4 values); [-1, 0] is the single pole at -1
  - `zeros` (`number[]`, optional, default=[]): zeros as pairs real, imaginary, real, imaginary (up to 4 values); [-1, 0] is the single pole at -1
  - `domain` (`string`, optional, default="s", choices=['s', 'z']): s for continuous time, z for discrete time
- Example: `{"component": "pole_zero_map", "params": {"poles": [-0.5, 2, -0.5, -2, -3, 0], "zeros": [-1, 0], "domain": "s"}}`

## root_locus
- Domain: `control-systems`
- Description: Root locus: the closed-loop poles walking across the s-plane as the gain increases from zero, with the critical gain where they cross into instability.
- Parameters:
  - `poles` (`number[]`, optional, default=[0, 0, -1, 0, -2, 0]): open-loop poles as pairs real, imaginary, real, imaginary (up to 4 values); [-1, 0] is the single pole at -1
  - `zeros` (`number[]`, optional, default=[]): open-loop zeros as pairs real, imaginary, real, imaginary (up to 4 values); [-1, 0] is the single pole at -1
  - `k_max` (`number`, optional, default=10): largest gain to sweep, 0.5 to 200
- Example: `{"component": "root_locus", "params": {"poles": [0, 0, -1, 0, -2, 0], "zeros": [], "k_max": 10}}`

## time_response
- Domain: `control-systems`
- Description: Step or impulse response of a system from its poles and zeros, with rise time, overshoot and settling time marked and the pole-zero map beside it.
- Parameters:
  - `poles` (`number[]`, optional, default=[-1, 2, -1, -2]): poles as pairs real, imaginary, real, imaginary (up to 4 values); [-1, 0] is the single pole at -1
  - `zeros` (`number[]`, optional, default=[]): zeros as pairs real, imaginary, real, imaginary (up to 4 values); [-1, 0] is the single pole at -1
  - `gain` (`number`, optional, default=1): overall gain
  - `kind` (`string`, optional, default="step", choices=['step', 'impulse']): input signal
- Example: `{"component": "time_response", "params": {"poles": [-1, 2, -1, -2], "zeros": [], "gain": 5, "kind": "step"}}`

## btree_index
- Domain: `databases`
- Description: B-tree index built from keys, then one key inserted or searched.
- Parameters:
  - `keys` (`number[]`, optional): 3-12 different numbers 0-99
  - `then` (`string`, optional, default="search", choices=['none', 'insert', 'search']): after building
  - `key` (`number`, optional, default=12): key to insert or search, 0-99
- Example: `{"component": "btree_index", "params": {"keys": [10, 20, 5, 6, 12, 30, 7, 17], "then": "search", "key": 12}}`

## database_table
- Domain: `databases`
- Description: A table as rows are inserted, updated, deleted or selected, with the SQL shown.
- Parameters:
  - `columns` (`string[]`, optional): 2-5 column names; the first is the key
  - `rows` (`string[]`, optional): 1-6 rows like '1, alice, shipped'
  - `operations` (`string[]`, optional, default=[]): 'insert a, b' | 'update row 2 col value' | 'delete row 1' | 'select row 2'
- Example: `{"component": "database_table", "params": {"columns": ["id", "customer", "status"], "rows": ["1, alice, shipped", "2, bob, pending"], "operations": ["insert 3, carol, shipped", "update row 2 status shipped", "delete row 1"]}}`

## sql_join
- Domain: `databases`
- Description: Visualize SQL JOINs with matching rows, unmatched records, and NULL values.
- Parameters:
  - `join_type` (`string`, optional, default="full", choices=['inner', 'left', 'right', 'full']): SQL join type
  - `left_rows` (`object[]`, optional, default=[{"id": 1, "name": "Alice"}, {"id": 2, "name": "Bob"}, {"id": 3, "name": "Carol"}]): Rows in the left table
  - `right_rows` (`object[]`, optional, default=[{"id": 1, "department": "Engineering"}, {"id": 2, "department": "Sales"}, {"id": 4, "department": "Finance"}]): Rows in the right table
  - `key` (`string`, optional, default="id"): Column used to match records
- Example: `{"component": "sql_join", "params": {"join_type": "full", "left_rows": [{"id": 1, "name": "Alice"}, {"id": 2, "name": "Bob"}, {"id": 3, "name": "Carol"}], "right_rows": [{"id": 1, "department": "Engineering"}, {"id": 2, "department": "Sales"}, {"id": 4, "department": "Finance"}], "key": "id"}}`

## ac_waveform
- Domain: `electrical`
- Description: Animated sine wave(s) with a moving marker. Use 3 phases to show a balanced three-phase supply.
- Parameters:
  - `phases` (`integer`, optional, default=1, choices=[1, 3]): 1 for single-phase, 3 for three-phase
  - `frequency_hz` (`number`, optional, default=50): Supply frequency, used for the period note
  - `title` (`string`, optional, default=""): Heading
- Example: `{"component": "ac_waveform", "params": {"phases": 3, "frequency_hz": 50, "title": "Three-phase supply"}}`

## circuit
- Domain: `electrical`
- Description: A closed loop circuit with 1-6 elements and animated current flow. Element format 'type:label'; types: battery, ac_source, resistor, capacitor, inductor, lamp, switch.
- Parameters:
  - `elements` (`string[]`, required*): e.g. ['battery:12 V', 'resistor:R = 4 Ω', 'capacitor:C']
  - `title` (`string`, optional, default=""): Heading
- Example: `{"component": "circuit", "params": {"elements": ["ac_source:230 V", "resistor:R", "inductor:L"], "title": "Series RL circuit"}}`

## circuit_diagram
- Domain: `electrical`
- Description: Circuit schematic of 1-6 standard symbols. Types: cell, resistor, variable_resistor, capacitor, inductor, switch, closed_switch, diode, zener, thermistor.
- Parameters:
  - `elements` (`string[]`, optional): 'type:label' round the loop, e.g. ['cell:12 V', 'resistor:R_1']
  - `current` (`string`, optional, default=""): current arrow label, e.g. 'I'
- Example: `{"component": "circuit_diagram", "params": {"elements": ["cell:12 V", "resistor:R_1", "switch:S", "diode:D"], "current": "I"}}`

## phasor_diagram
- Domain: `electrical`
- Description: Rotating phasor arrows on a circle. Shows magnitude and phase angle of voltages or currents (empty list = balanced three-phase set).
- Parameters:
  - `phasors` (`object[]`, optional, default=[]): Up to 6 phasors
  - `rotate` (`boolean`, optional, default=true): Spin the phasors counter-clockwise
  - `title` (`string`, optional, default=""): Heading
- Example: `{"component": "phasor_diagram", "params": {"phasors": [{"label": "Va", "magnitude": 1, "angle_deg": 0}, {"label": "Vb", "magnitude": 1, "angle_deg": -120}, {"label": "Vc", "magnitude": 1, "angle_deg": 120}], "rotate": true, "title": "Phasors"}}`

## power_triangle
- Domain: `electrical`
- Description: Right triangle of real power P, reactive power Q and apparent power S with the power-factor angle. Use for power factor and reactive power.
- Parameters:
  - `real_power_kw` (`number`, optional, default=4): Real power P in kW, above 0
  - `power_factor` (`number`, optional, default=0.8): Power factor cos(phi), between 0.1 and 1
  - `lagging` (`boolean`, optional, default=true): True for an inductive (lagging) load, false for a capacitive (leading) load
  - `title` (`string`, optional, default=""): Heading
- Example: `{"component": "power_triangle", "params": {"real_power_kw": 4, "power_factor": 0.8, "lagging": true, "title": "Power triangle"}}`

## rotating_field
- Domain: `electrical`
- Description: Stator cross-section showing how three-phase currents create a rotating magnetic field, with the synchronous speed formula Ns = 120 f / P.
- Parameters:
  - `poles` (`integer`, optional, default=2, choices=[2, 4, 6]): Number of poles
  - `frequency_hz` (`number`, optional, default=50): Supply frequency in Hz
- Example: `{"component": "rotating_field", "params": {"poles": 2, "frequency_hz": 50}}`

## synchronous_motor
- Domain: `electrical`
- Description: Cross-section of a synchronous motor: the rotor locks onto the rotating stator field and turns at exactly synchronous speed; a dial and torque meter show the load angle growing as load increases.
- Parameters:
  - `poles` (`integer`, optional, default=2, choices=[2, 4, 6]): Number of poles
  - `frequency_hz` (`number`, optional, default=50): Supply frequency in Hz
- Example: `{"component": "synchronous_motor", "params": {"poles": 2, "frequency_hz": 50}}`

## torque_speed_curve
- Domain: `electrical`
- Description: Torque versus speed characteristic of a motor with a marker sliding along it. Use for comparing how motors behave under load.
- Parameters:
  - `motor` (`string`, optional, default="induction", choices=['induction', 'dc_shunt', 'dc_series', 'synchronous']): Motor type
  - `title` (`string`, optional, default=""): Heading
- Example: `{"component": "torque_speed_curve", "params": {"motor": "induction", "title": "Torque-speed curve"}}`

## transformer
- Domain: `electrical`
- Description: Two windings on an iron core: flux links them and the voltage scales by the turns ratio Vs/Vp = Ns/Np. Shows step-up or step-down.
- Parameters:
  - `turns_ratio` (`number`, optional, default=2): Ns/Np, between 0.1 and 10 (above 1 steps up, below 1 steps down)
  - `primary_volts` (`number`, optional, default=230): Primary voltage in volts, 1 to 1000000
  - `title` (`string`, optional, default=""): Heading
- Example: `{"component": "transformer", "params": {"turns_ratio": 2, "primary_volts": 230, "title": "Step-up transformer"}}`

## ad_as_model
- Domain: `finance`
- Description: Aggregate demand and supply: a demand or supply shock, then the long-run return to potential output.
- Parameters:
  - `event` (`string`, optional, default="positive_demand_shock", choices=['positive_demand_shock', 'negative_demand_shock', 'adverse_supply_shock', 'positive_supply_shock']): which shock
  - `long_run` (`boolean`, optional, default=true): also show the long-run adjustment
- Example: `{"component": "ad_as_model", "params": {"event": "positive_demand_shock", "long_run": true}}`

## binomial_tree
- Domain: `finance`
- Description: Recombining price tree and a European call valued by working backward from the last step with risk-neutral probability.
- Parameters:
  - `steps` (`integer`, optional, default=3): steps, 2 to 4
  - `up` (`number`, optional, default=1.1): up factor per step, 1.02 to 1.5
  - `down` (`number`, optional, default=0.9): down factor per step, 0.5 to 0.98
  - `rate` (`number`, optional, default=0.02): interest rate per step, e.g. 0.02
  - `strike` (`number`, optional, default=100): strike price (start price is 100), 50 to 200
- Example: `{"component": "binomial_tree", "params": {"steps": 3, "up": 1.1, "down": 0.9, "rate": 0.02, "strike": 100}}`

## bond_price_yield
- Domain: `finance`
- Description: Bond price against yield (inverse, convex); or duration tangent vs convexity parabola vs the real curve.
- Parameters:
  - `view` (`string`, optional, default="price_yield", choices=['price_yield', 'duration_convexity']): price curve, or duration and convexity
  - `coupon` (`number`, optional, default=5): coupon in percent, 0.5 to 12
  - `maturity` (`integer`, optional, default=10): years to maturity, 1 to 30
  - `yield_pct` (`number`, optional, default=5): starting yield in percent, 2 to 10
- Example: `{"component": "bond_price_yield", "params": {"view": "duration_convexity", "coupon": 5, "maturity": 10, "yield_pct": 5}}`

## brownian_motion
- Domain: `finance`
- Description: Random walk, Brownian motion or geometric Brownian motion (prices): many paths, and the histogram of where they end.
- Parameters:
  - `variant` (`string`, optional, default="brownian", choices=['random_walk', 'brownian', 'gbm']): random_walk, brownian or gbm (price model)
  - `paths` (`integer`, optional, default=8): paths drawn, 3 to 16
  - `volatility` (`number`, optional, default=0.2): yearly volatility, 0.02 to 1
  - `drift` (`number`, optional, default=0.05): yearly drift, -0.5 to 0.5
- Example: `{"component": "brownian_motion", "params": {"variant": "gbm", "paths": 8, "volatility": 0.2, "drift": 0.05}}`

## garch_volatility
- Domain: `finance`
- Description: Volatility clustering: returns over a band that widens after big moves (GARCH), or how volatility fades after one shock.
- Parameters:
  - `view` (`string`, optional, default="bands", choices=['bands', 'shock']): bands over returns, or decay after one shock
  - `alpha` (`number`, optional, default=0.1): reaction to the last move, 0.01 to 0.3
  - `beta` (`number`, optional, default=0.85): memory of past volatility, 0.3 to 0.97
  - `shock_at` (`integer`, optional, default=30): day of the big move (bands view), 5 to 80
- Example: `{"component": "garch_volatility", "params": {"view": "bands", "alpha": 0.1, "beta": 0.85, "shock_at": 30}}`

## is_lm_ad_as
- Domain: `finance`
- Description: IS-LM and AD-AS side by side, linked: one policy or supply shock moves both diagrams.
- Parameters:
  - `policy` (`string`, optional, default="monetary_expansion", choices=['monetary_expansion', 'monetary_contraction', 'fiscal_expansion', 'fiscal_contraction', 'adverse_supply_shock', 'positive_supply_shock']): which change
- Example: `{"component": "is_lm_ad_as", "params": {"policy": "monetary_expansion"}}`

## is_lm_model
- Domain: `finance`
- Description: IS-LM diagram: a monetary or fiscal policy change shifts one curve and moves interest rate and output.
- Parameters:
  - `policy` (`string`, optional, default="monetary_expansion", choices=['monetary_expansion', 'monetary_contraction', 'fiscal_expansion', 'fiscal_contraction']): which policy
- Example: `{"component": "is_lm_model", "params": {"policy": "monetary_expansion"}}`

## option_greeks
- Domain: `finance`
- Description: Option value curve sharpening toward its payoff as time runs out, with delta tangent and a Greek (delta, gamma, theta, vega) beside it.
- Parameters:
  - `greek` (`string`, optional, default="delta", choices=['delta', 'gamma', 'theta', 'vega']): which Greek to profile
  - `option_type` (`string`, optional, default="call", choices=['call', 'put']): call or put
  - `strike` (`number`, optional, default=100): strike price
  - `volatility` (`number`, optional, default=0.25): yearly volatility, 0.05 to 1
- Example: `{"component": "option_greeks", "params": {"greek": "gamma", "option_type": "call", "strike": 100, "volatility": 0.25}}`

## option_payoff
- Domain: `finance`
- Description: Option profit or loss at expiry as a hockey stick with break-even and max gain/loss; also straddle, bull spread, collar.
- Parameters:
  - `kind` (`string`, optional, default="call", choices=['call', 'put']): call or put
  - `strategy` (`string`, optional, default="single", choices=['single', 'straddle', 'bull_spread', 'collar']): position shape
  - `strike` (`number`, optional, default=100): strike price
  - `premium` (`number`, optional, default=5): price paid per share
  - `side` (`string`, optional, default="long", choices=['long', 'short']): long (buy) or short (sell)
- Example: `{"component": "option_payoff", "params": {"kind": "call", "strategy": "single", "strike": 100, "premium": 5, "side": "long"}}`

## order_book_matching
- Domain: `finance`
- Description: Limit order book with bids, asks and spread: a buy order sweeps price levels, partly fills, or joins the queue (price-time priority).
- Parameters:
  - `scenario` (`string`, optional, default="market_buy", choices=['market_buy', 'partial_fill', 'limit_joins_queue']): what the incoming order does
  - `depth` (`integer`, optional, default=4): price levels per side, 3 to 5
- Example: `{"component": "order_book_matching", "params": {"scenario": "partial_fill", "depth": 4}}`

## solow_growth
- Domain: `finance`
- Description: Solow growth model: change savings, population growth or depreciation and watch the steady state move.
- Parameters:
  - `change` (`string`, optional, default="increase_savings", choices=['increase_savings', 'decrease_savings', 'population_growth', 'increase_depreciation']): what changes
- Example: `{"component": "solow_growth", "params": {"change": "increase_savings"}}`

## supply_demand
- Domain: `finance`
- Description: Supply and demand curves; one curve shifts and the equilibrium price and quantity move.
- Parameters:
  - `event` (`string`, optional, default="demand_increase", choices=['demand_increase', 'demand_decrease', 'supply_increase', 'supply_decrease']): what happens
  - `size` (`number`, optional, default=2): how far the curve shifts, 1 to 3
- Example: `{"component": "supply_demand", "params": {"event": "demand_increase", "size": 2}}`

## yield_curve_shift
- Domain: `finance`
- Description: Yield curve (3M to 30Y) morphing under a parallel shift, steepening, flattening or inversion, with what it means.
- Parameters:
  - `shift` (`string`, optional, default="steepen", choices=['parallel_up', 'parallel_down', 'steepen', 'flatten', 'invert']): how the curve moves
  - `size_bps` (`number`, optional, default=100): size in basis points, 10 to 250
- Example: `{"component": "yield_curve_shift", "params": {"shift": "invert", "size_bps": 100}}`

## parallelogram_area
- Domain: `geometry`
- Description: Shears a parallelogram while keeping its base and parallel boundaries fixed, showing the unchanged height and area b × h.
- Parameters:
  - `base_length` (`number`, optional, default=3.4): Length of the shared horizontal base, from 2.8 to 4.2
  - `height` (`number`, optional, default=2.1): Perpendicular distance between the parallel lines, from 1.5 to 2.8
  - `shear` (`number`, optional, default=0.9): How far the top edge shifts horizontally in either direction, from 0.3 to 1.2
  - `title` (`string`, optional, default="Same base, same height"): Short heading for the visual proof
- Example: `{"component": "parallelogram_area", "params": {"base_length": 3.4, "height": 2.1, "shear": 0.9, "title": "Same base, same height"}}`

## code_walkthrough
- Domain: `learn`
- Description: Shows up to 8 lines of code and highlights them one at a time with a short note per line. Use to explain code or an algorithm line by line. For longer code use several scenes with first_line set so numbering continues; narration should mention the lines in order.
- Parameters:
  - `lines` (`string[]`, required*): 1-8 lines of code, indentation with spaces, each under 60 characters
  - `notes` (`string[]`, required*): One short plain-words note per line, same order and same count as lines (under 70 chars each)
  - `language` (`string`, optional, default="python"): Language name shown as a label
  - `title` (`string`, optional, default=""): Heading, e.g. 'Binary search'
  - `first_line` (`integer`, optional, default=1): Number of the first line shown, so long code can be split across scenes
- Example: `{"component": "code_walkthrough", "params": {"lines": ["def total(xs):", "    s = 0", "    for x in xs:", "        s += x", "    return s"], "notes": ["Define a function taking a list", "Start the running sum at zero", "Visit each item in turn", "Add the item to the sum", "Give the sum back"], "language": "python", "title": "Summing a list", "first_line": 1}}`

## problem_statement
- Domain: `learn`
- Description: A numerical problem laid out as what is Given and what to Find. Use right after the title in a worked-problem video.
- Parameters:
  - `given` (`string[]`, required*): 2-6 given values, short, e.g. 'Supply frequency f = 50 Hz'
  - `find` (`string`, required*): What must be found, e.g. 'Synchronous speed N_s'
  - `title` (`string`, optional, default="Problem"): Heading
- Example: `{"component": "problem_statement", "params": {"given": ["Supply frequency f = 50 Hz", "Number of poles P = 4"], "find": "Synchronous speed N_s", "title": "Problem"}}`

## solution_steps
- Domain: `learn`
- Description: A worked solution: 2-5 steps (6 at most), each with a name, one formula line and a short note, then a boxed final answer. Use after problem_statement. Put one calculation per step (formula, substitution, result).
- Parameters:
  - `title` (`string`, optional, default="Solution"): Heading
  - `steps` (`object[]`, required*): 2-5 steps in order
  - `answer` (`string`, optional, default=""): Final answer with its unit, e.g. 'N_s = 1500 rpm'. Leave empty to skip the answer box.
- Example: `{"component": "solution_steps", "params": {"title": "Solution", "steps": [{"label": "Write the formula", "math": "N_s = \\frac{120 f}{P}", "note": "Speed set by frequency and poles"}, {"label": "Substitute", "math": "N_s = \\frac{120 \\times 50}{4}", "note": "f = 50 Hz, P = 4"}, {"label": "Calculate", "math": "N_s = 1500", "note": "Units are rpm"}], "answer": "N_s = 1500 rpm"}}`

## trace_table
- Domain: `learn`
- Description: A dry-run table that fills in one row per step, to follow how variables change while an algorithm or process runs.
- Parameters:
  - `columns` (`string[]`, required*): 2-6 column headings, e.g. variable names
  - `rows` (`string[]`, required*): Up to 8 rows, cells separated by '|', e.g. 'lo=0 | hi=6 | mid=3'. Same cell count as columns.
  - `title` (`string`, optional, default="Dry run"): Heading
- Example: `{"component": "trace_table", "params": {"columns": ["step", "lo", "hi", "mid"], "rows": ["1 | 0 | 6 | 3", "2 | 4 | 6 | 5", "3 | 4 | 4 | 4"], "title": "Tracing the search"}}`

## attention_head
- Domain: `machine-learning`
- Description: One self-attention head: project each word into a query, key and value, score every pair, then mix the values by the scores. With several heads it shows the split into parallel heads and the concatenation back.
- Parameters:
  - `tokens` (`string[]`, optional, default=["The", "cat", "sat", "on", "mat"]): the sentence as tokens (words or sub-words, 2 to 8, each a short string)
  - `causal` (`boolean`, optional, default=true): hide future words, as a language model does while generating
  - `heads` (`integer`, optional, default=1): 1 shows a single head in three stages; 2 to 4 shows several heads side by side
- Example: `{"component": "attention_head", "params": {"tokens": ["The", "cat", "sat", "on", "mat"], "causal": true, "heads": 1}}`

## attention_heatmap
- Domain: `machine-learning`
- Description: Attention as a grid of who looks at whom: raw scores, scaling, the causal mask, then softmax turning each row into shares that add to one. Optionally with arcs from one word to the words it attends to.
- Parameters:
  - `tokens` (`string[]`, optional, default=["The", "cat", "sat", "on", "mat"]): the sentence as tokens (words or sub-words, 2 to 8, each a short string)
  - `causal` (`boolean`, optional, default=true): mask out future words
  - `view` (`string`, optional, default="both", choices=['heatmap', 'arcs', 'both']): which picture
  - `query_index` (`integer`, optional, default=-1): which word the arcs start from, counting from 0; -1 means the last word
- Example: `{"component": "attention_heatmap", "params": {"tokens": ["The", "cat", "sat", "down"], "causal": true, "view": "both", "query_index": -1}}`

## kv_cache
- Domain: `machine-learning`
- Description: The KV cache in LLM decoding: each new token writes its key and value into a slot (a sliding window overwrites the oldest), or a timeline comparing the work with and without the cache.
- Parameters:
  - `view` (`string`, optional, default="cache", choices=['cache', 'timeline']): slots filling up, or the work saved
  - `steps` (`integer`, optional, default=8): tokens generated, 3 to 12
  - `window` (`integer`, optional, default=0): sliding-window size; 0 keeps every token
- Example: `{"component": "kv_cache", "params": {"view": "cache", "steps": 8, "window": 4}}`

## neural_network
- Domain: `machine-learning`
- Description: Feed-forward neural network, layer by layer, with an optional forward pass.
- Parameters:
  - `layers` (`number[]`, optional): neurons per layer, 2-6 layers of 1-8, e.g. [3, 5, 4, 2]
  - `forward_pass` (`boolean`, optional, default=true): animate data flowing through
- Example: `{"component": "neural_network", "params": {"layers": [3, 5, 4, 2], "forward_pass": true}}`

## positional_encoding
- Domain: `machine-learning`
- Description: Positional encoding in a transformer: sine and cosine waves of different speeds giving every position a unique pattern, how that pattern is added to a word's embedding, or the whole table seen from above as a heatmap.
- Parameters:
  - `view` (`string`, optional, default="waves", choices=['waves', 'sum', 'heatmap']): which picture
  - `tokens` (`string[]`, optional, default=["The", "cat", "sat", "on", "mat"]): the words for the sum view (words or sub-words, 2 to 8, each a short string)
  - `d_model` (`integer`, optional, default=8): embedding size, an even number from 4 to 16
  - `n_positions` (`integer`, optional, default=12): how many positions to draw, 4 to 24
- Example: `{"component": "positional_encoding", "params": {"view": "waves", "tokens": ["The", "cat", "sat", "on", "mat"], "d_model": 8, "n_positions": 12}}`

## qkv_projection
- Domain: `machine-learning`
- Description: Query, key and value: the same word embedding multiplied by three weight matrices, lighting up each word's row in Q, K and V.
- Parameters:
  - `tokens` (`string[]`, optional, default=["The", "cat", "sat", "on"]): the sentence as tokens (words or sub-words, 2 to 8, each a short string)
  - `d_head` (`integer`, optional, default=3): size of each query, key and value vector, 2 to 4
- Example: `{"component": "qkv_projection", "params": {"tokens": ["I", "love", "maths"], "d_head": 3}}`

## branch_prediction
- Domain: `microelectronics`
- Description: Branch prediction: the predicted path versus the real one, the flush penalty on a miss, and the saturating-counter state machine.
- Parameters:
  - `predictor` (`string`, optional, default="2bit", choices=['static', '1bit', '2bit']): predictor type
  - `outcomes` (`number[]`, optional, default=[1, 1, 0, 1, 1, 0]): branch outcomes in order, 1 = taken, 0 = not taken (up to 8)
- Example: `{"component": "branch_prediction", "params": {"predictor": "2bit", "outcomes": [1, 1, 0, 1]}}`

## cache_access
- Domain: `microelectronics`
- Description: Set-associative cache: each address is split into tag, index and offset, the set is searched, and the access hits or replaces a line (LRU or FIFO).
- Parameters:
  - `addresses` (`number[]`, optional, default=[0, 4, 0, 32, 64, 0, 4]): byte addresses 0-255 to look up in order (up to 8)
  - `sets` (`integer`, optional, default=4): number of sets (1, 2, 4 or 8)
  - `ways` (`integer`, optional, default=2): ways per set, 1 to 4
  - `policy` (`string`, optional, default="lru", choices=['lru', 'fifo']): replacement policy
- Example: `{"component": "cache_access", "params": {"addresses": [0, 4, 0, 32, 64], "sets": 4, "ways": 2, "policy": "lru"}}`

## cpu_pipeline
- Domain: `microelectronics`
- Description: 5-stage CPU pipeline (IF ID EX MEM WB) as a cycle-by-cycle grid: stall bubbles labelled with their cause, forwarding arrows, and branch flushes.
- Parameters:
  - `program` (`string`, optional, default="raw_hazard", choices=['raw_hazard', 'load_use', 'independent', 'branch']): instruction sequence
  - `forwarding` (`boolean`, optional, default=true): forward results between stages instead of stalling
  - `branch_policy` (`string`, optional, default="stall", choices=['stall', 'predict_not_taken', 'predict_taken']): how branches are handled
- Example: `{"component": "cpu_pipeline", "params": {"program": "raw_hazard", "forwarding": false, "branch_policy": "stall"}}`

## memory_system
- Domain: `microelectronics`
- Description: Memory system: the cache hierarchy with latencies and average access time, the address and data buses with RAM row/column selection, or DMA moving a block while the CPU stays free.
- Parameters:
  - `view` (`string`, optional, default="hierarchy", choices=['hierarchy', 'bus', 'dma']): which picture
  - `levels` (`integer`, optional, default=3): cache levels in the hierarchy view, 1 to 3
  - `words` (`integer`, optional, default=8): words moved in the dma view, 1 to 8
- Example: `{"component": "memory_system", "params": {"view": "hierarchy", "levels": 3, "words": 8}}`

## mosfet_channel
- Domain: `microelectronics`
- Description: MOSFET cross-section: the inversion channel forms as VGS passes the threshold and pinches off as VDS rises, with the drain current. Views: cross-section, or the I_D-V_DS characteristics.
- Parameters:
  - `kind` (`string`, optional, default="nmos", choices=['nmos', 'pmos']): transistor type (voltages are magnitudes for pmos)
  - `vgs` (`number`, optional, default=0.0): starting gate-source voltage in volts
  - `vds` (`number`, optional, default=0.0): starting drain-source voltage in volts
  - `view` (`string`, optional, default="cross_section", choices=['cross_section', 'characteristics']): which picture
- Example: `{"component": "mosfet_channel", "params": {"kind": "nmos", "vgs": 0.0, "vds": 0.0, "view": "cross_section"}}`

## pn_junction
- Domain: `microelectronics`
- Description: PN junction: electrons and holes diffusing across the junction, a depletion region that widens in reverse bias and narrows in forward bias. Views: carriers, band diagram, I-V curve.
- Parameters:
  - `bias_v` (`number`, optional, default=0.0): bias voltage in volts, -1 (reverse) to 0.65 (forward)
  - `view` (`string`, optional, default="carriers", choices=['carriers', 'bands', 'iv']): which picture
- Example: `{"component": "pn_junction", "params": {"bias_v": 0.0, "view": "carriers"}}`

## serial_bus
- Domain: `microelectronics`
- Description: Serial bus waveforms with the sampling instants and frame fields: SPI (all four modes), I2C, UART, USB (NRZI and bit stuffing), CAN (with arbitration), and a differential pair that cancels noise.
- Parameters:
  - `variant` (`string`, optional, default="spi", choices=['spi', 'i2c', 'uart', 'usb', 'can', 'diff']): protocol
  - `data` (`number[]`, optional, default=[165]): bytes to send, 0-255 (at most 2)
  - `mode` (`integer`, optional, default=0): SPI mode 0-3 (CPOL, CPHA); for UART 0 = no parity, 1 = even, 2 = odd
- Example: `{"component": "serial_bus", "params": {"variant": "spi", "data": [165], "mode": 0}}`

## electric_field
- Domain: `physics`
- Description: Field arrows around 1-4 point charges.
- Parameters:
  - `charges` (`number[]`, optional): signed strengths, 1-4 values in -3..3, e.g. [1, -1]
- Example: `{"component": "electric_field", "params": {"charges": [2, -1]}}`

## falling_objects
- Domain: `physics`
- Description: Shapes dropped under gravity, bouncing off floor and walls.
- Parameters:
  - `objects` (`integer`, optional, default=3): shapes, 1-5
  - `bounciness` (`number`, optional, default=0.7): 0 (dead) to 0.95 (very bouncy)
- Example: `{"component": "falling_objects", "params": {"objects": 3, "bounciness": 0.7}}`

## gear_train
- Domain: `physics`
- Description: Two meshing gears; the tooth counts set the speed and torque ratio.
- Parameters:
  - `driver_teeth` (`integer`, optional, default=15): teeth on the driving gear, 8 to 40
  - `driven_teeth` (`integer`, optional, default=25): teeth on the driven gear, 8 to 60
- Example: `{"component": "gear_train", "params": {"driver_teeth": 15, "driven_teeth": 25}}`

## lens_rays
- Domain: `physics`
- Description: Parallel rays through a convex or concave lens.
- Parameters:
  - `kind` (`string`, optional, default="converging", choices=['converging', 'diverging']): lens type
  - `rays` (`integer`, optional, default=5): rays, 3-9
- Example: `{"component": "lens_rays", "params": {"kind": "converging", "rays": 5}}`

## pendulum
- Domain: `physics`
- Description: Simulated pendulum; 2-3 bobs are chaotic with a traced path.
- Parameters:
  - `bobs` (`integer`, optional, default=1, choices=[1, 2, 3]): number of bobs
  - `length` (`number`, optional, default=3.0): length in metres, 1-3.4
  - `angle_degrees` (`number`, optional, default=35): start angle in degrees, 5-90
- Example: `{"component": "pendulum", "params": {"bobs": 1, "length": 3.0, "angle_degrees": 35}}`

## standing_wave
- Domain: `physics`
- Description: Animated standing waves for chosen harmonics.
- Parameters:
  - `harmonics` (`number[]`, optional): 1-4 numbers from 1-6, e.g. [1, 2, 3]
- Example: `{"component": "standing_wave", "params": {"harmonics": [1, 2, 3]}}`

## damper_windings
- Domain: `power-systems`
- Description: Damper (amortisseur) windings in a synchronous machine's rotor: how slip makes bars cut flux and the induced current pulls the rotor back in step.
- Parameters:
  - `poles` (`integer`, optional, default=4): number of poles, an even number from 2 to 8
  - `slip` (`number`, optional, default=0.05): starting slip, 0 to 0.5
- Example: `{"component": "damper_windings", "params": {"poles": 4, "slip": 0.05}}`

## dc_dc_converter
- Domain: `power-systems`
- Description: DC-DC converter (buck, boost, buck-boost): the switching schematic, the inductor current ramping up and down, and the output-to-input ratio curve as the duty cycle changes.
- Parameters:
  - `topology` (`string`, optional, default="buck", choices=['buck', 'boost', 'buck_boost']): converter type
  - `vin` (`number`, optional, default=12): input voltage in volts, 1 to 1000
  - `duty` (`number`, optional, default=0.5): fraction of each period the switch is on, 0.1 to 0.9
  - `view` (`string`, optional, default="both", choices=['schematic', 'waveforms', 'both']): which pictures
- Example: `{"component": "dc_dc_converter", "params": {"topology": "buck", "vin": 12, "duty": 0.4, "view": "both"}}`

## foc_transform
- Domain: `power-systems`
- Description: Field-oriented (vector) motor control: Clarke and Park transforms turning three sine currents into flat d and q values, the rotating d-q frame, torque from the q-axis current, or the full control block diagram.
- Parameters:
  - `view` (`string`, optional, default="clarke_park", choices=['clarke_park', 'dq_frame', 'torque', 'block_diagram']): which picture
  - `frequency_hz` (`number`, optional, default=50): electrical frequency in Hz, 1 to 400
- Example: `{"component": "foc_transform", "params": {"view": "clarke_park", "frequency_hz": 50}}`

## power_grid
- Domain: `power-systems`
- Description: An electrical grid: generator, buses, lines and loads with power-flow arrows and a fault that breakers isolate, or substation bus layouts (single bus, double bus, breaker ring) with the route the current takes.
- Parameters:
  - `layout` (`string`, optional, default="radial", choices=['radial', 'ring', 'single_bus', 'double_bus', 'ring_bus']): grid or substation layout
  - `loads` (`integer`, optional, default=3): loads or feeders, 1 to 4
  - `show_fault` (`boolean`, optional, default=true): show a fault and the breakers clearing it
- Example: `{"component": "power_grid", "params": {"layout": "radial", "loads": 3, "show_fault": true}}`

## power_stability
- Domain: `power-systems`
- Description: Power-system stability: the rotor angle swinging after a disturbance, the equal-area criterion for a fault cleared at a chosen angle, or a generator's short-circuit current decaying from subtransient to steady state.
- Parameters:
  - `view` (`string`, optional, default="swing", choices=['swing', 'equal_area', 'fault_current']): which picture
  - `inertia_h` (`number`, optional, default=5): inertia constant H in seconds, 1 to 12 (swing view)
  - `mechanical_power` (`number`, optional, default=0.8): mechanical power in per unit, 0.1 to 1.2
  - `clearing_angle_deg` (`number`, optional, default=52): angle at which the fault is cleared, 20 to 80 degrees (equal_area view)
  - `dc_offset` (`boolean`, optional, default=true): include the decaying DC offset (fault_current view)
- Example: `{"component": "power_stability", "params": {"view": "equal_area", "inertia_h": 5, "mechanical_power": 0.8, "clearing_angle_deg": 52, "dc_offset": true}}`

## pwm_inverter
- Domain: `power-systems`
- Description: Pulse-width modulation: a triangle carrier racing a sine reference to make switching pulses, driving a single-phase H-bridge (bipolar or unipolar) or a three-phase inverter.
- Parameters:
  - `circuit` (`string`, optional, default="pwm", choices=['pwm', 'h_bridge', 'three_phase']): what to show
  - `modulation` (`string`, optional, default="bipolar", choices=['bipolar', 'unipolar']): H-bridge switching style (only for h_bridge)
  - `modulation_index` (`number`, optional, default=0.8): reference amplitude over carrier amplitude, 0.1 to 1
  - `carrier_ratio` (`integer`, optional, default=15): carrier frequency over reference frequency, 9 to 31
- Example: `{"component": "pwm_inverter", "params": {"circuit": "three_phase", "modulation": "bipolar", "modulation_index": 0.9, "carrier_ratio": 21}}`
