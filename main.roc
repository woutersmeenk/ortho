app [main!] { pf: platform "https://github.com/roc-lang/basic-cli/releases/download/0.28.1/7brgwR8YUqfeGrkdfF1V4GPPN7DnP7ftqub9KcrTEZtr.tar.zst" }

CellState : [Shaded, Unshaded, Unknown]

Cell : { state : CellState }

CellPos : (U64, U64)

ClueType : [Island(U64)]

Clue : {
	clue_type : ClueType,
	cell_pos : CellPos,
}

Puzzle : {
	width : U64,
	height : U64,
	cells : List(Cell),
	clues : List(Clue),
}

cell_at : Puzzle, CellPos -> Try(Cell, [OutOfBounds])
cell_at = |puzzle, (x, y)|
	if x < puzzle.width and y < puzzle.height {
		List.get(puzzle.cells, y * puzzle.width + x)
	} else {
		Err(OutOfBounds)
	}

main! = |_args| Ok({})

puzzle : Puzzle
puzzle = {
	width: 2,
	height: 2,
	cells: [
		{ state: Unshaded },
		{ state: Shaded },
		{ state: Unknown },
		{ state: Unknown },
	],
	clues: [{ clue_type: Island(1), cell_pos: (0, 0) }],
}

expect cell_at(puzzle, (0, 0)) == Ok({ state: Unshaded })
expect cell_at(puzzle, (1, 0)) == Ok({ state: Shaded })
expect cell_at(puzzle, (1, 1)) == Ok({ state: Unknown })
expect cell_at(puzzle, (2, 0)) == Err(OutOfBounds)
expect cell_at(puzzle, (0, 2)) == Err(OutOfBounds)
