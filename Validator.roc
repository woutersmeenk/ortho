import Puzzle

Validator :: [].{
	is_valid : Puzzle -> Bool
	is_valid = |puzzle|
		puzzle.rules.all(
			|rule| match rule {
				NeighbourCount => is_neighbour_count_valid(puzzle)
				ShadedConnected => is_shaded_connected(puzzle)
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

# unknowns may become shaded, so they bridge; unshaded cells block
is_shaded_connected : Puzzle -> Bool
is_shaded_connected = |puzzle|
	match puzzle.cells.find_first_index(|cell| cell.state == Shaded) {
		Err(NotFound) => Bool.True
		Ok(start) => {
			reached = reach_shaded(puzzle, [start], [start])
			reached_shaded = puzzle.cells.map_with_index(
				|cell, index| cell.state == Shaded and reached.contains(index),
			).count_if(|connected| connected)
			reached_shaded == puzzle.cells.count_if(|cell| cell.state == Shaded)
		}
	}

reach_shaded : Puzzle, List(U64), List(U64) -> List(U64)
reach_shaded = |puzzle, pending, seen|
	match pending.last() {
		Err(ListWasEmpty) => seen
		Ok(index) => {
			x = index.rem_by(puzzle.width)
			y = index.div_by(puzzle.width)
			neighbours = [
				{ x: x.minus_try(1) ?? puzzle.width, y },
				{ x: x.plus_try(1) ?? puzzle.width, y },
				{ x, y: y.minus_try(1) ?? puzzle.height },
				{ x, y: y.plus_try(1) ?? puzzle.height },
			]
			fresh = neighbours
				.keep_if(|pos| puzzle.cell_at(pos).state != Unshaded)
				.map(|pos| pos.y * puzzle.width + pos.x)
				.keep_if(|next| !seen.contains(next))
			reach_shaded(puzzle, pending.drop_last(1).concat(fresh), seen.concat(fresh))
		}
	}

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

connected : Puzzle
connected = {
	width: 2,
	height: 2,
	cells: [
		{ state: Shaded },
		{ state: Shaded },
		{ state: Shaded },
		{ state: Unshaded },
	],
	clues: [],
	rules: [ShadedConnected],
}

## orthogonally connected shaded cells pass
expect Validator.is_valid(connected) == Bool.True

## diagonal contact does not connect shaded cells
expect Validator.is_valid({
	..connected,
	cells: [
		{ state: Shaded },
		{ state: Unshaded },
		{ state: Unshaded },
		{ state: Shaded },
	],
}) == Bool.False

## no shaded cells are connected
expect Validator.is_valid({
	..connected,
	cells: List.repeat({ state: Unshaded }, 4),
}) == Bool.True

## unknowns may still join separate shaded cells
expect Validator.is_valid({
	..connected,
	width: 3,
	height: 1,
	cells: [{ state: Shaded }, { state: Unknown }, { state: Shaded }],
}) == Bool.True

## an unreachable shaded cell fails even with unknowns around
expect Validator.is_valid({
	..connected,
	width: 3,
	height: 3,
	cells: [
		{ state: Shaded },
		{ state: Unshaded },
		{ state: Shaded },
		{ state: Unshaded },
		{ state: Unknown },
		{ state: Unshaded },
		{ state: Unshaded },
		{ state: Unshaded },
		{ state: Unshaded },
	],
}) == Bool.False
