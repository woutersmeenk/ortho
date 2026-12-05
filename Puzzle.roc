CellState : [Shaded, Unshaded, Unknown]

Cell : { state : CellState }

CellPos : (U64, U64)

Puzzle := {
	width : U64,
	height : U64,
	cells : List(Cell),
	clues : List(Clue),
	rules : List(Rule),
}.{
	Clue := { type : [Filled(U64)], pos : CellPos }
	Rule := [NeighbourCount]

	is_eq : _

	cell_at : Puzzle, CellPos -> Cell
	cell_at = |puzzle, (x, y)|
		if x < puzzle.width and y < puzzle.height {
			puzzle.cells.get(y * puzzle.width + x) ?? { state: Unshaded }
		} else {
			{ state: Unshaded }
		}

	neighbourhood : Puzzle, CellPos -> List(CellPos)
	neighbourhood = |puzzle, (cx, cy)| {
		x0 = cx.minus_try(1) ?? puzzle.width
		x2 = cx.plus_try(1) ?? puzzle.width
		y0 = cy.minus_try(1) ?? puzzle.height
		y2 = cy.plus_try(1) ?? puzzle.height
		[
			(x0, y0),
			(cx, y0),
			(x2, y0),
			(x0, cy),
			(cx, cy),
			(x2, cy),
			(x0, y2),
			(cx, y2),
			(x2, y2),
		]
			.keep_if(|(x, y)| x < puzzle.width and y < puzzle.height)
	}

}

puzzle1 : Puzzle
puzzle1 = {
	width: 1,
	height: 1,
	cells: [{ state: Shaded }],
	clues: [],
	rules: [],
}

# in-bounds lookup
expect puzzle1.cell_at((0, 0)) == { state: Shaded }

# x out of bounds defaults to unshaded
expect puzzle1.cell_at((1, 0)) == { state: Unshaded }

# y out of bounds defaults to unshaded
expect puzzle1.cell_at((0, 1)) == { state: Unshaded }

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

# row-major index across columns
expect puzzle2.cell_at((1, 0)) == { state: Unshaded }

# row-major index across rows
expect puzzle2.cell_at((0, 1)) == { state: Unknown }

puzzle3 : Puzzle
puzzle3 = {
	width: 3,
	height: 3,
	cells: List.repeat({ state: Unshaded }, 9),
	clues: [],
	rules: [],
}

# centre covers the whole grid
expect puzzle3.neighbourhood((1, 1)) == [
	(0, 0),
	(1, 0),
	(2, 0),
	(0, 1),
	(1, 1),
	(2, 1),
	(0, 2),
	(1, 2),
	(2, 2),
]

# corner keeps only in-grid cells
expect puzzle3.neighbourhood((0, 0)) == [
	(0, 0),
	(1, 0),
	(0, 1),
	(1, 1),
]

# right edge keeps only in-grid cells
expect puzzle3.neighbourhood((2, 1)) == [
	(1, 0),
	(2, 0),
	(1, 1),
	(2, 1),
	(1, 2),
	(2, 2),
]
