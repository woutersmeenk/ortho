import Puzzle

Checker :: [].{
	check : Puzzle -> Bool
	check = |puzzle| puzzle.rules.all(|rule| check_rule(puzzle, rule))
}

check_rule : Puzzle, Puzzle.Rule -> Bool
check_rule = |puzzle, rule|
	match rule {
		NeighbourCount => check_neighbour_count(puzzle)
	}

check_neighbour_count : Puzzle -> Bool
check_neighbour_count = |puzzle|
	puzzle.clues.all(
		|clue|
			match clue.type {
				Filled(expected) => {
					positions = puzzle.neighbourhood(clue.pos)
					shaded = positions.count_if(|pos|
						(puzzle.cell_at(pos) ?? { state: Unshaded }).state == Shaded)
					unknown = positions.count_if(|pos|
						(puzzle.cell_at(pos) ?? { state: Unshaded }).state == Unknown)
					shaded <= expected and expected <= shaded + unknown
				}
			},
	)

puzzle : Puzzle
puzzle = {
	width: 1,
	height: 1,
	cells: [{ state: Shaded }],
	clues: [{ type: Filled(1), pos: (0, 0) }],
	rules: [NeighbourCount],
}

# exact shaded count
expect Checker.check(puzzle) == Bool.True

# shaded count exceeds clue
expect Checker.check({ ..puzzle, clues: [{ type: Filled(0), pos: (0, 0) }] }) == Bool.False

# unknown cell can still satisfy clue
expect Checker.check({ ..puzzle, cells: [{ state: Unknown }] }) == Bool.True

# too few cells to reach clue
expect Checker.check({
	..puzzle,
	width: 2,
	height: 2,
	cells: List.repeat({ state: Unknown }, 4),
	clues: [{ type: Filled(5), pos: (0, 0) }],
}) == Bool.False

# clue exceeds reachable shaded count
expect Checker.check({
	..puzzle,
	cells: [{ state: Unknown }],
	clues: [{ type: Filled(2), pos: (0, 0) }],
}) == Bool.False

# zero clue on unshaded cell
expect Checker.check({
	..puzzle,
	cells: [{ state: Unshaded }],
	clues: [{ type: Filled(0), pos: (0, 0) }],
}) == Bool.True

# every clue must pass
expect Checker.check({
	..puzzle,
	clues: [
		{ type: Filled(1), pos: (0, 0) },
		{ type: Filled(0), pos: (0, 0) },
	],
}) == Bool.False

# no clues always passes
expect Checker.check({ ..puzzle, clues: [] }) == Bool.True
