app [main!] {
	pf: platform "https://github.com/roc-lang/basic-cli/releases/download/0.28.1/7brgwR8YUqfeGrkdfF1V4GPPN7DnP7ftqub9KcrTEZtr.tar.zst",
	rand: "https://github.com/kili-ilo/roc-random/releases/download/0.9.3/HoULZB8QzktiNPYSe9myzy9JQzm1nMbjDPVWoA63QpVf.tar.zst",
}

import Puzzle
import Solver
import View
import Generator
import pf.Path
import pf.Random exposing [seed_u32!]
import pf.Stdout

main! : List(_) => Try({}, _)
main! = |_args| {
	puzzle : Puzzle
	puzzle = {
		width: 3,
		height: 3,
		cells: List.repeat({ state: Unknown }, 9),
		clues: [
			{ type: Filled(6), pos: { x: 0, y: 1 } },
			{ type: Filled(6), pos: { x: 1, y: 1 } },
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
			{ type: Filled(1), pos: { x: 0, y: 0 } },
			{ type: Filled(2), pos: { x: 1, y: 0 } },
			{ type: Filled(3), pos: { x: 0, y: 1 } },
		],
		rules: [],
	}

	var $filled = puzzle
	var $gen = Err(NotUnique)
	strategies = [FillClues, ConnectShaded]
	seed = 345211 # + seed_u32!()?
	var $attempt = 0.U32

	while True {
		$attempt = $attempt + 1
		$filled = Generator.random_fill({
			width: 7,
			height: 7,
			seed: seed + $attempt,
		})
		$gen = Generator.generate_with_seed($filled, { seed: seed + $attempt, strategies })

		match $gen {
			Ok(_) => {
				Stdout.line!("attempt ${$attempt.to_str()}: unique")?
				break
			}
			Err(NotUnique) => {
				Stdout.line!("attempt ${$attempt.to_str()}: not unique")?
			}
		}
	}

	gen = match $gen {
		Ok(unique) => unique
		Err(NotUnique) => crash "main: loop ended without a unique puzzle"
	}

	steps = Solver.next_steps(gen, strategies)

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
		\\      ${Str.join_with(steps.map(View.to_svg), "\n      ")}
		\\      ${View.to_svg($filled)}
		\\    </div>
		\\  </body>
		\\</html>

	Path.write_utf8!("ortho.html", html)
}
