import Puzzle
import Checker exposing [check]

Solver :: [].{
	solve : Puzzle -> List(Puzzle)
	solve = |puzzle|
		match puzzle.cells.find_first_index(|cell| cell.state == Unknown) {
			Err(NotFound) => if (check(puzzle)) [puzzle] else []
			Ok(index) =>
				[Shaded, Unshaded].join_map(
					|state| {
						cells = puzzle.cells.set(index, { state: state }) ?? crash "Unknown index ${index.to_str()}"
						next = { ..puzzle, cells }
						if (check(next)) solve(next) else []
					},
				)
		}
}

# ...
# 66.
# ...
# Solution:
unsolved : Puzzle
unsolved = {
	width: 3,
	height: 3,
	cells: List.repeat({ state: Unknown }, 9),
	clues: [
		{ type: Filled(6), pos: (0, 1) },
		{ type: Filled(6), pos: (1, 1) },
	],
	rules: [NeighbourCount],
}

expect check(unsolved) == Bool.True
expect Solver.solve(unsolved).len() == 1
expect Solver.solve(unsolved).all(check)
expect Solver.solve(unsolved).map(|solution| solution.cells.map(|cell| cell.state)) == [
	[Shaded, Shaded, Unshaded, Shaded, Shaded, Unshaded, Shaded, Shaded, Unshaded],
]
expect Solver.solve({ ..unsolved, clues: unsolved.clues.append({ type: Filled(0), pos: (0, 2) }) }).len() == 0
expect Solver.solve({ ..unsolved, clues: [{ type: Filled(6), pos: (0, 1) }] }).len() == 8
