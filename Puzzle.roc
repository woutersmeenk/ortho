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

	cell_at : Puzzle, CellPos -> Try(Cell, [OutOfBounds])
	cell_at = |puzzle, (x, y)|
		if x < puzzle.width and y < puzzle.height {
			puzzle.cells.get(y * puzzle.width + x)
		} else {
			Err(OutOfBounds)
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
	}

}

example : Puzzle
example = {
	width: 3,
	height: 3,
	cells: [
		{ state: Shaded },
		{ state: Unshaded },
		{ state: Shaded },
		{ state: Unshaded },
		{ state: Shaded },
		{ state: Unshaded },
		{ state: Shaded },
		{ state: Unshaded },
		{ state: Shaded },
	],
	clues: [
		{ type: Filled(2), pos: (0, 0) },
		{ type: Filled(5), pos: (1, 1) },
		{ type: Filled(2), pos: (2, 2) },
	],
	rules: [NeighbourCount],
}

expect example.cell_at((0, 0)) == Ok({ state: Shaded })
expect example.cell_at((3, 0)) == Err(OutOfBounds)
