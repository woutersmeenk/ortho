app [main!] { pf: platform "https://github.com/roc-lang/basic-cli/releases/download/0.28.1/7brgwR8YUqfeGrkdfF1V4GPPN7DnP7ftqub9KcrTEZtr.tar.zst" }

import Puzzle
import Checker
import Solver
import View
import pf.Path

main! = |_args| {
	puzzle : Puzzle
	puzzle = {
		width: 3,
		height: 3,
		cells: List.repeat({ state: Unknown }, 9),
		clues: [
			{ type: Filled(6), pos: (0, 1) },
			{ type: Filled(6), pos: (1, 1) },
		],
		rules: [NeighbourCount],
	}

	example : Puzzle
	example = {
		width: 2,
		height: 2,
		cells: [
			{ state: Unknown },
			{ state: Shaded },
			{ state: Unshaded },
			{ state: Shaded },
		],
		clues: [
			{ type: Filled(1), pos: (0, 0) },
			{ type: Filled(2), pos: (1, 0) },
			{ type: Filled(3), pos: (0, 1) },
		],
		rules: [],
	}

	html =
		\\<!doctype html>
		\\<html>
		\\  <head>
		\\    <meta charset="utf-8">
		\\    <title>ortho</title>
		\\    <style>svg { width: 100%; height: 100%; }</style>
		\\  </head>
		\\  <body>
		\\    <div style="width: 300px; height: 300px">
		\\      ${View.to_svg(puzzle)}
		\\      ${View.to_svg(example)}
		\\    </div>
		\\  </body>
		\\</html>

	Path.write_utf8!("ortho.html", html)
}
