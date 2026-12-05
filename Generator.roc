import Puzzle
import Solver
import rand.Random
import pf.Random as Pf exposing [seed_u32!]

Generator :: [].{

	## effectful entry point: draws a fresh seed and delegates to the pure core
	generate! : Puzzle => Try(Puzzle, _)
	generate! = |solved| {
		seed = seed_u32!()?
		Ok(generate_with_seed(solved, seed))
	}

	## pure core: one clue per cell, then drop clues while the solution stays unique
	generate_with_seed : Puzzle, U32 -> Puzzle
	generate_with_seed = |solved, seed| {
		clues = solved.cells.map_with_index(
			|_, index| {
				pos = { x: index.rem_by(solved.width), y: index.div_by(solved.width) }
				shaded =
					solved.neighbourhood(pos).count_if(|p| solved.cell_at(p).state == Shaded)
				{ type: Filled(shaded), pos: pos }
			},
		)
		minimize(
			{
				..solved,
				cells: List.repeat({ state: Unknown }, solved.cells.len()),
				clues: clues,
			},
			Random.seed(seed),
		)
	}

	## a fully solved grid with random cell states
	random_solved : { width : U64, height : U64, seed : U32 } -> Puzzle
	random_solved = |{ width, height, seed }| {
		cell_generator = Random.map(
			Random.bool,
			|shaded| if shaded {
				{ state: Shaded }
			} else {
				{ state: Unshaded }
			},
		)
		cells = Random.step(
			Random.seed(seed),
			Random.list(cell_generator, width * height),
		).value
		{
			width: width,
			height: height,
			cells: cells,
			clues: [],
			rules: [NeighbourCount],
		}
	}
}

## try every clue once in random order: a clue that breaks uniqueness now can
## only break it more once other clues are removed, so a single pass is enough
minimize : Puzzle, Random.State -> Puzzle
minimize = |puzzle, state| {
	{ value: clues, .. } = Random.step(state, Random.shuffle(puzzle.clues))
	clues.fold(
		puzzle,
		|current, clue| {
			candidate = { ..current, clues: current.clues.keep_if(|c| c.pos != clue.pos) }
			if Solver.solve(candidate).len() == 1 {
				candidate
			} else {
				current
			}
		},
	)
}

solved : Puzzle
solved = {
	width: 3,
	height: 3,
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
	clues: [],
	rules: [NeighbourCount],
}

## the generated puzzle keeps exactly one solution
expect Solver.solve(Generator.generate_with_seed(solved, 1)).len() == 1

## the same seed generates the same puzzle
expect Generator.generate_with_seed(solved, 1) == Generator.generate_with_seed(solved, 1)

## minimising keeps the clues a solver actually needs
expect !Generator.generate_with_seed(solved, 1).clues.is_empty()

## every remaining clue is needed for uniqueness
expect {
	generated = Generator.generate_with_seed(solved, 1)
	generated.clues.all(
		|clue| {
			fewer = { ..generated, clues: generated.clues.keep_if(|c| c.pos != clue.pos) }
			Solver.solve(fewer).len() != 1
		},
	)
}

random_puzzle : Puzzle
random_puzzle = Generator.random_solved({ width: 3, height: 3, seed: 7 })

## a random solved state has no unknown cells
expect random_puzzle.cells.all(|cell| cell.state != Unknown)

## a random solved state keeps the requested width
expect random_puzzle.width == 3

## a random solved state keeps the requested height
expect random_puzzle.height == 3

## different seeds give different grids
expect random_puzzle != Generator.random_solved({ width: 3, height: 3, seed: 8 })
