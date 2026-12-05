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

solved : Puzzle
solved = {
	..unsolved,
	cells: [
		{ state: Shaded },
		{ state: Shaded },
		{ state: Unshaded },
		{ state: Shaded },
		{ state: Shaded },
		{ state: Unshaded },
		{ state: Shaded },
		{ state: Shaded },
		{ state: Unshaded },
	],
}

empty_clues : Puzzle
empty_clues = {
	width: 1,
	height: 1,
	cells: [{ state: Unknown }],
	clues: [],
	rules: [NeighbourCount],
}

mixed : Puzzle
mixed = {
	width: 2,
	height: 1,
	cells: [{ state: Shaded }, { state: Unknown }],
	clues: [],
	rules: [NeighbourCount],
}

# partial puzzle can still be satisfied
expect check(unsolved) == Bool.True

# unique solution
expect Solver.solve(unsolved).len() == 1

# solutions pass the checker
expect Solver.solve(unsolved).all(check)

# exact solution grid
expect Solver.solve(unsolved) == [solved]

# solved input returns itself
expect Solver.solve(solved) == [solved]

# solved input failing the clues has no solutions
expect Solver.solve({ ..solved, clues: [{ type: Filled(9), pos: (1, 1) }] }) == []

# no clues gives every cell state
expect Solver.solve(empty_clues).len() == 2

# unknown cells are filled around known ones
expect Solver.solve(mixed) == [
	{ ..mixed, cells: [{ state: Shaded }, { state: Shaded }] },
	{ ..mixed, cells: [{ state: Shaded }, { state: Unshaded }] },
]

# conflicting clue removes all solutions
expect Solver.solve({
	..unsolved,
	clues: unsolved.clues.append({ type: Filled(0), pos: (0, 2) }),
}).len() == 0

# removing a clue leaves multiple solutions
expect Solver.solve({ ..unsolved, clues: [{ type: Filled(6), pos: (0, 1) }] }).len() == 8

# all relaxed solutions pass the checker
expect Solver.solve({ ..unsolved, clues: [{ type: Filled(6), pos: (0, 1) }] }).all(check)
