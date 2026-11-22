app [main!] { pf: platform "https://github.com/roc-lang/basic-cli/releases/download/0.28.1/7brgwR8YUqfeGrkdfF1V4GPPN7DnP7ftqub9KcrTEZtr.tar.zst" }

CellState : [Shaded, Unshaded, Unknown]

Cell : { state : CellState }

CellPos : (U64, U64)

ClueType : [Filled(U64)]

Clue := {
	type : ClueType,
	pos : CellPos,
}

Rule := [NeighbourCount]

Puzzle := {
	width : U64,
	height : U64,
	cells : List(Cell),
	clues : List(Clue),
	rules : List(Rule),
}.{

	cell_at : Puzzle, CellPos -> Try(Cell, [OutOfBounds])
	cell_at = |puzzle, (x, y)|
		if x < puzzle.width and y < puzzle.height {
			List.get(puzzle.cells, y * puzzle.width + x)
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

check_neighbour_count : Puzzle -> Bool
check_neighbour_count = |puzzle|
	puzzle.clues
		|> List.all(
			|clue|
				match clue.type {
					Filled(expected) =>
						puzzle.neighbourhood(clue.pos)
							|> List.count_if(|pos|
								(puzzle.cell_at(pos) ?? { state: Unshaded }).state == Shaded)
							== expected
				},
		)

check_rule : Puzzle, Rule -> Bool
check_rule = |puzzle, rule|
	match rule {
		NeighbourCount => check_neighbour_count(puzzle)
	}

check : Puzzle -> Bool
check = |puzzle|
	puzzle.rules
		|> List.all(|rule| check_rule(puzzle, rule))

main! = |_args| Ok({})

puzzle : Puzzle
puzzle = {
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

wrong : Puzzle
wrong = { ..puzzle, clues: [{ type: Filled(6), pos: (1, 1) }] }

expect puzzle.cell_at((0, 0)) == Ok({ state: Shaded })
expect puzzle.cell_at((3, 0)) == Err(OutOfBounds)
expect check(puzzle) == Bool.True
expect check(wrong) == Bool.False
