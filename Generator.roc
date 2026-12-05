import Puzzle
import Solver
import pf.Random

Generator :: [].{

	## effectful entry point: draws a fresh seed and delegates to the pure core
	generate! : Puzzle => Try(Puzzle, _)
	generate! = |solved| {
		seed = Random.seed_u64!()?
		Ok(generate_with_seed(solved, seed))
	}

	## pure core: one clue per cell, then drop clues while the solution stays unique
	generate_with_seed : Puzzle, U64 -> Puzzle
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
			seed,
		)
	}

	## a fully solved grid with random cell states
	random_solved : { width : U64, height : U64, seed : U64 } -> Puzzle
	random_solved = |{ width, height, seed }| {
		{
			width: width,
			height: height,
			cells: random_cells({ count: width * height, seed: seed }),
			clues: [],
			rules: [NeighbourCount],
		}
	}
}

## linear congruential generator; the 2^31 modulus keeps the product inside U64
next : U64 -> U64
next = |seed| (seed.rem_by(2147483648) * 1103515245 + 12345).rem_by(2147483648)

random_cells : { count : U64, seed : U64 } -> List(Puzzle.Cell)
random_cells = |{ count, seed }| {
	if count == 0 {
		[]
	} else {
		next_seed = next(seed)
		state = if next_seed.rem_by(2) == 0 {
			Shaded
		} else {
			Unshaded
		}
		List.prepend(random_cells({ count: count - 1, seed: next_seed }), { state: state })
	}
}

## take elements out of the list one by one in a random order
shuffle : List(a), U64 -> (List(a), U64)
shuffle = |items, seed| {
	if items.is_empty() {
		([], seed)
	} else {
		next_seed = next(seed)
		index = next_seed.rem_by(items.len())
		item = items.get(index) ?? crash "shuffle index out of bounds"
		(shuffled, final_seed) = shuffle(items.drop_swap(index), next_seed)
		(List.prepend(shuffled, item), final_seed)
	}
}

## try every clue once in random order: a clue that breaks uniqueness now can
## only break it more once other clues are removed, so a single pass is enough
minimize : Puzzle, U64 -> Puzzle
minimize = |puzzle, seed| {
	(clues, _) = shuffle(puzzle.clues, seed)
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

minimal : Bool
minimal = {
	generated = Generator.generate_with_seed(solved, 1)
	generated.clues.all(
		|clue| {
			fewer = { ..generated, clues: generated.clues.keep_if(|c| c.pos != clue.pos) }
			Solver.solve(fewer).len() != 1
		},
	)
}

## every remaining clue is needed for uniqueness
expect minimal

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
