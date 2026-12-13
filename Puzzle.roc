Puzzle := {
	width : U64,
	height : U64,
	cells : List(Cell),
	clues : List(Clue),
	rules : List(Rule),
}.{
	CellState : [Shaded, Unshaded, Unknown]

	Cell : { state : CellState }

	CellPos : { x : U64, y : U64 }

	Clue := { type : [Filled(U64)], pos : CellPos }
	Rule := [NeighbourCount, ShadedConnected].{ is_eq : _ }

	is_eq : _

	cell_at : Puzzle, CellPos -> Cell
	cell_at = |puzzle, pos|
		if pos.x < puzzle.width and pos.y < puzzle.height {
			puzzle.cells.get(puzzle.cell_pos_to_index(pos)) ?? { state: Unshaded }
		} else {
			{ state: Unshaded }
		}

	cell_index_to_pos : Puzzle, U64 -> CellPos
	cell_index_to_pos = |puzzle, index|
		{ x: index.rem_by(puzzle.width), y: index.div_by(puzzle.width) }

	cell_pos_to_index : Puzzle, CellPos -> U64
	cell_pos_to_index = |puzzle, pos|
		pos.y * puzzle.width + pos.x

	neighbourhood : Puzzle, CellPos -> List(CellPos)
	neighbourhood = |puzzle, pos| {
		x0 = pos.x.minus_try(1) ?? puzzle.width
		x2 = pos.x.plus_try(1) ?? puzzle.width
		y0 = pos.y.minus_try(1) ?? puzzle.height
		y2 = pos.y.plus_try(1) ?? puzzle.height
		[
			{ x: x0, y: y0 },
			{ x: pos.x, y: y0 },
			{ x: x2, y: y0 },
			{ x: x0, y: pos.y },
			{ x: pos.x, y: pos.y },
			{ x: x2, y: pos.y },
			{ x: x0, y: y2 },
			{ x: pos.x, y: y2 },
			{ x: x2, y: y2 },
		]
			.keep_if(|p| p.x < puzzle.width and p.y < puzzle.height)
	}

	orthogonal : Puzzle, CellPos -> List(CellPos)
	orthogonal = |puzzle, pos|
		puzzle.neighbourhood(pos).keep_if(
			|next| next != pos and (next.x == pos.x or next.y == pos.y),
		)
}

puzzle1 : Puzzle
puzzle1 = {
	width: 1,
	height: 1,
	cells: [{ state: Shaded }],
	clues: [],
	rules: [],
}

## in-bounds lookup
expect puzzle1.cell_at({ x: 0, y: 0 }) == { state: Shaded }

## x out of bounds defaults to unshaded
expect puzzle1.cell_at({ x: 1, y: 0 }) == { state: Unshaded }

## y out of bounds defaults to unshaded
expect puzzle1.cell_at({ x: 0, y: 1 }) == { state: Unshaded }

puzzle2 : Puzzle
puzzle2 = {
	width: 2,
	height: 2,
	cells: [
		{ state: Shaded },
		{ state: Unshaded },
		{ state: Unknown },
		{ state: Shaded },
	],
	clues: [],
	rules: [],
}

## row-major index across columns
expect puzzle2.cell_at({ x: 1, y: 0 }) == { state: Unshaded }

## row-major index across rows
expect puzzle2.cell_at({ x: 0, y: 1 }) == { state: Unknown }

## list index maps back to its row-major position
expect [0, 1, 2, 3].map(|index| puzzle2.cell_index_to_pos(index)) == [
	{ x: 0, y: 0 },
	{ x: 1, y: 0 },
	{ x: 0, y: 1 },
	{ x: 1, y: 1 },
]

## position maps back to its list index
expect [0, 1, 2, 3]
	.map(|index| puzzle2.cell_index_to_pos(index))
	.map(|pos| puzzle2.cell_pos_to_index(pos)) == [0, 1, 2, 3]

puzzle3 : Puzzle
puzzle3 = {
	width: 3,
	height: 3,
	cells: List.repeat({ state: Unshaded }, 9),
	clues: [],
	rules: [],
}

## centre covers the whole grid
expect puzzle3.neighbourhood({ x: 1, y: 1 }) == [
	{ x: 0, y: 0 },
	{ x: 1, y: 0 },
	{ x: 2, y: 0 },
	{ x: 0, y: 1 },
	{ x: 1, y: 1 },
	{ x: 2, y: 1 },
	{ x: 0, y: 2 },
	{ x: 1, y: 2 },
	{ x: 2, y: 2 },
]

## corner keeps only in-grid cells
expect puzzle3.neighbourhood({ x: 0, y: 0 }) == [
	{ x: 0, y: 0 },
	{ x: 1, y: 0 },
	{ x: 0, y: 1 },
	{ x: 1, y: 1 },
]

## right edge keeps only in-grid cells
expect puzzle3.neighbourhood({ x: 2, y: 1 }) == [
	{ x: 1, y: 0 },
	{ x: 2, y: 0 },
	{ x: 1, y: 1 },
	{ x: 2, y: 1 },
	{ x: 1, y: 2 },
	{ x: 2, y: 2 },
]

## centre has four side neighbours and no diagonals
expect puzzle3.orthogonal({ x: 1, y: 1 }) == [
	{ x: 1, y: 0 },
	{ x: 0, y: 1 },
	{ x: 2, y: 1 },
	{ x: 1, y: 2 },
]

## corner has only two side neighbours
expect puzzle3.orthogonal({ x: 0, y: 0 }) == [
	{ x: 1, y: 0 },
	{ x: 0, y: 1 },
]
