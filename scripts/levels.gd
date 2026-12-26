class_name Levels
extends RefCounted
## 10 handcrafted stealth-grid levels for ONE WRONG MOVE.
## Verified solvable with our BFS script!

const DATA: Array[Dictionary] = [
	{
		"name": "01 • FIRST STEP",
		"hint": "Swipe or tap to move. Reach the gold vault.",
		"dashes": 1,
		"map": [
			"#######",
			"#S...E#",
			"#.#.#.#",
			"#.....#",
			"#######",
		],
		"guards": [
			{"path": [[3, 1], [3, 3]], "vision": 1},
		],
		"lasers": [],
	},
	{
		"name": "02 • TWIN SWEEP",
		"hint": "Collect the cyan key. Use WAIT to time lasers.",
		"dashes": 1,
		"map": [
			"#######",
			"#S.#.E#",
			"#..#..#",
			"#.K...#",
			"#..#..#",
			"#######",
		],
		"guards": [],
		"lasers": [
			{"cells": [[2, 2], [2, 3]], "period": 2, "on": [0]},
			{"cells": [[4, 2], [4, 3]], "period": 2, "on": [1]},
		],
	},
	{
		"name": "03 • CRACKDOWN",
		"hint": "Cracked tiles collapse right after you leave them.",
		"dashes": 1,
		"map": [
			"#######",
			"#SCCC.#",
			"#.#.C.#",
			"#K..C.#",
			"#....E#",
			"#######",
		],
		"guards": [
			{"path": [[2, 3], [4, 3]], "vision": 1},
		],
		"lasers": [
			{"cells": [[5, 2], [5, 3]], "period": 3, "on": [0]},
		],
	},
	{
		"name": "04 • LOCKPICK",
		"hint": "Step on the green plate (P) to unlock the vault door.",
		"dashes": 1,
		"map": [
			"########",
			"#S..#.E#",
			"#.#.#.D#",
			"#...#..#",
			"#.#P#.K#",
			"#......#",
			"########",
		],
		"guards": [
			{"path": [[5, 3], [5, 5]], "vision": 2},
		],
		"lasers": [
			{"cells": [[2, 3], [3, 3]], "period": 2, "on": [1]},
		],
	},
	{
		"name": "05 • CROSSFIRE",
		"hint": "Two intersecting patrols. One wrong turn ends the run.",
		"dashes": 1,
		"map": [
			"########",
			"#S..K..#",
			"#.#..#.#",
			"#......#",
			"#.#..#.#",
			"#..#..E#",
			"########",
		],
		"guards": [
			{"path": [[1, 3], [2, 3], [3, 3], [4, 3], [5, 3], [6, 3]], "vision": 1},
			{"path": [[4, 1], [4, 2], [4, 3], [4, 4]], "vision": 1},
		],
		"lasers": [
			{"cells": [[5, 5]], "period": 3, "on": [0, 1]},
		],
	},
	{
		"name": "06 • PHASE GAP",
		"hint": "Tap DASH + a direction to jump 2 tiles through danger!",
		"dashes": 2,
		"map": [
			"########",
			"#S.#..E#",
			"#..#.#.#",
			"#..K...#",
			"#..#.#.#",
			"########",
		],
		"guards": [
			{"path": [[4, 3], [6, 3]], "vision": 1},
		],
		"lasers": [
			{"cells": [[2, 1], [2, 2], [2, 3], [2, 4]], "period": 2, "on": [0]},
			{"cells": [[5, 1]], "period": 2, "on": [1]},
		],
	},
	{
		"name": "07 • GLASS HALL",
		"hint": "Never backtrack on collapsed tiles.",
		"dashes": 2,
		"map": [
			"########",
			"#SCCCCK#",
			"#C####C#",
			"#C.P.DC#",
			"#C####C#",
			"#CCCCCE#",
			"########",
		],
		"guards": [
			{"path": [[2, 3], [4, 3]], "vision": 1},
		],
		"lasers": [
			{"cells": [[3, 1]], "period": 2, "on": [0]},
			{"cells": [[3, 5]], "period": 2, "on": [1]},
		],
	},
	{
		"name": "08 • SENTINEL",
		"hint": "Two keys, one locked door, zero room for error.",
		"dashes": 2,
		"map": [
			"#########",
			"#S..#..K#",
			"#.#.#.#.#",
			"#..P...D#",
			"#.#.#.#E#",
			"#K..#...#",
			"#########",
		],
		"guards": [
			{"path": [[1, 3], [2, 3], [3, 3], [4, 3]], "vision": 1},
			{"path": [[5, 1], [5, 2], [5, 3], [5, 4]], "vision": 1},
		],
		"lasers": [
			{"cells": [[6, 3]], "period": 3, "on": [0, 1]},
			{"cells": [[2, 5]], "period": 2, "on": [0]},
		],
	},
	{
		"name": "09 • ZERO MARGIN",
		"hint": "Combine WAIT, plates, keys, and phase dashes.",
		"dashes": 2,
		"map": [
			"#########",
			"#S.C.#.K#",
			"#.#C.#.C#",
			"#..C..DC#",
			"#.#.#..E#",
			"#K.P.C..#",
			"#########",
		],
		"guards": [
			{"path": [[2, 5], [3, 5], [4, 5], [5, 5]], "vision": 1},
			{"path": [[5, 3], [6, 3]], "vision": 1},
		],
		"lasers": [
			{"cells": [[3, 2], [3, 3]], "period": 2, "on": [1]},
			{"cells": [[6, 4]], "period": 3, "on": [0]},
		],
	},
	{
		"name": "10 • THE $1K VAULT",
		"hint": "Final gauntlet. Claim the $1,000 Vault Proof Code.",
		"dashes": 3,
		"map": [
			"#########",
			"#S..#..K#",
			"#.#C#C#.#",
			"#..P...D#",
			"#C###C#C#",
			"#K..#..C#",
			"#.#.#.#.#",
			"#......E#",
			"#########",
		],
		"guards": [
			{"path": [[1, 7], [2, 7], [3, 7], [4, 7], [5, 7], [6, 7]], "vision": 1},
			{"path": [[5, 1], [5, 2], [5, 3], [5, 4]], "vision": 1},
			{"path": [[2, 3], [3, 3], [4, 3]], "vision": 1},
		],
		"lasers": [
			{"cells": [[3, 1]], "period": 2, "on": [0]},
			{"cells": [[6, 5]], "period": 3, "on": [0, 1]},
			{"cells": [[7, 2]], "period": 2, "on": [1]},
		],
	},
]
