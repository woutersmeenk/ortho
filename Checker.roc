import Puzzle

Checker :: [].{
	check : Puzzle -> Bool
	check = |puzzle| puzzle.rules.all(|rule| check_rule(puzzle, rule))
}

check_rule = |puzzle, rule|
	match rule {
		NeighbourCount => check_neighbour_count(puzzle)
	}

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

example : Puzzle
example = {
	width: 1,
	height: 1,
	cells: [{ state: Shaded }],
	clues: [{ type: Filled(1), pos: (0, 0) }],
	rules: [NeighbourCount],
}

wrong : Puzzle
wrong = { ..example, clues: [{ type: Filled(0), pos: (0, 0) }] }

expect Checker.check(example) == Bool.True
expect Checker.check(wrong) == Bool.False
expect Checker.check({ ..example, cells: [{ state: Unknown }] }) == Bool.True
expect Checker.check({
	..example,
	width: 2,
	height: 2,
	cells: List.repeat({ state: Unknown }, 4),
	clues: [{ type: Filled(5), pos: (0, 0) }],
}) == Bool.False
expect Checker.check({ ..example, cells: [{ state: Unknown }], clues: [{ type: Filled(2), pos: (0, 0) }] }) == Bool.False
expect Checker.check({
	..example,
	cells: [{ state: Unshaded }],
	clues: [{ type: Filled(0), pos: (0, 0) }],
}) == Bool.True
expect Checker.check({
	..example,
	clues: [
		{ type: Filled(1), pos: (0, 0) },
		{ type: Filled(0), pos: (0, 0) },
	],
}) == Bool.False
expect Checker.check({ ..example, clues: [] }) == Bool.True
