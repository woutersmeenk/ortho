import Puzzle
import Validator exposing [is_valid]

Solver :: [].{
	solve : Puzzle -> [Solution(Puzzle), MultipleSolutions, NoSolution]
	solve = |puzzle|
		match solutions(puzzle) {
			[] => NoSolution
			[found] => Solution(found)
			[_, _, ..] => MultipleSolutions
		}
}

# stops at two solutions, enough to tell unique from ambiguous
solutions : Puzzle -> List(Puzzle)
solutions = |puzzle|
	match puzzle.cells.find_first_index(|cell| cell.state == Unknown) {
		Err(NotFound) => if (is_valid(puzzle)) [puzzle] else []
		Ok(index) =>
			[Shaded, Unshaded].fold(
				[],
				|found, state| {
					if found.len() == 2 {
						found
					} else {
						cells = puzzle.cells.set(index, { state: state }) ?? crash "Unknown index ${index.to_str()}"
						next = { ..puzzle, cells }
						if (is_valid(next)) found.concat(solutions(next)) else found
					}
				},
			)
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
		{ type: Filled(6), pos: { x: 0, y: 1 } },
		{ type: Filled(6), pos: { x: 1, y: 1 } },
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

## partial puzzle can still be satisfied
expect is_valid(unsolved) == Bool.True

## unique solution
expect Solver.solve(unsolved) == Solution(solved)

## solved input returns itself
expect Solver.solve(solved) == Solution(solved)

## solved input failing the clues has no solutions
expect Solver.solve({ ..solved, clues: [{ type: Filled(9), pos: { x: 1, y: 1 } }] }) == NoSolution

empty_clues : Puzzle
empty_clues = {
	width: 1,
	height: 1,
	cells: [{ state: Unknown }],
	clues: [],
	rules: [NeighbourCount],
}

## no clues gives every cell state
expect Solver.solve(empty_clues) == MultipleSolutions

mixed : Puzzle
mixed = {
	width: 2,
	height: 1,
	cells: [{ state: Shaded }, { state: Unknown }],
	clues: [],
	rules: [NeighbourCount],
}

## unknown cells are filled around known ones
expect Solver.solve(mixed) == MultipleSolutions

## conflicting clue removes all solutions
expect Solver.solve({
	..unsolved,
	clues: unsolved.clues.append({ type: Filled(0), pos: { x: 0, y: 2 } }),
}) == NoSolution

## removing a clue leaves multiple solutions
expect Solver.solve({ ..unsolved, clues: [{ type: Filled(6), pos: { x: 0, y: 1 } }] }) == MultipleSolutions

example : Puzzle
example = {
	width: 2,
	height: 2,
	cells: List.repeat({ state: Unknown }, 4),
	clues: [
		{ type: Filled(3), pos: { x: 0, y: 0 } },
		{ type: Filled(3), pos: { x: 1, y: 0 } },
		{ type: Filled(3), pos: { x: 0, y: 1 } },
		{ type: Filled(3), pos: { x: 1, y: 1 } },
	],
	rules: [NeighbourCount],
}

expect Solver.solve(example) == MultipleSolutions
