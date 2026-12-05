import Puzzle

Validator :: [].{
	is_valid : Puzzle -> Bool
	is_valid = |puzzle|
		puzzle.rules.all(
			|rule| match rule {
				NeighbourCount => is_neighbour_count_valid(puzzle)
			},
		)
}

is_neighbour_count_valid : Puzzle -> Bool
is_neighbour_count_valid = |puzzle|
	puzzle.clues.all(
		|clue|
			match clue.type {
				Filled(expected) => {
					states = puzzle.neighbourhood(clue.pos).map(|pos| puzzle.cell_at(pos).state)
					shaded = states.count_if(|state| state == Shaded)
					unknown = states.count_if(|state| state == Unknown)
					shaded <= expected and expected <= shaded + unknown
				}
			},
	)

puzzle : Puzzle
puzzle = {
	width: 1,
	height: 1,
	cells: [{ state: Shaded }],
	clues: [{ type: Filled(1), pos: { x: 0, y: 0 } }],
	rules: [NeighbourCount],
}

## exact shaded count
expect Validator.is_valid(puzzle) == Bool.True

## shaded count exceeds clue
expect Validator.is_valid({
	..puzzle,
	clues: [{ type: Filled(0), pos: { x: 0, y: 0 } }],
}) == Bool.False

## unknown cell can still satisfy clue
expect Validator.is_valid({ ..puzzle, cells: [{ state: Unknown }] }) == Bool.True

## too few cells to reach clue
expect Validator.is_valid({
	..puzzle,
	width: 2,
	height: 2,
	cells: List.repeat({ state: Unknown }, 4),
	clues: [{ type: Filled(5), pos: { x: 0, y: 0 } }],
}) == Bool.False

## clue exceeds reachable shaded count
expect Validator.is_valid({
	..puzzle,
	cells: [{ state: Unknown }],
	clues: [{ type: Filled(2), pos: { x: 0, y: 0 } }],
}) == Bool.False

## zero clue on unshaded cell
expect Validator.is_valid({
	..puzzle,
	cells: [{ state: Unshaded }],
	clues: [{ type: Filled(0), pos: { x: 0, y: 0 } }],
}) == Bool.True

## every clue must pass
expect Validator.is_valid({
	..puzzle,
	clues: [
		{ type: Filled(1), pos: { x: 0, y: 0 } },
		{ type: Filled(0), pos: { x: 0, y: 0 } },
	],
}) == Bool.False

## no clues always passes
expect Validator.is_valid({ ..puzzle, clues: [] }) == Bool.True
