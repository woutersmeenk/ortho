import Puzzle
import Solver
import pf.Random

Generator :: [].{
	# effectful entry point: draws a fresh seed and delegates to the pure core
	generate! : Puzzle => Puzzle
	generate! = |solved| generate_with_seed(solved, Random.seed_u64!() ?? 0)

	# pure core: one clue per cell, then drop clues while the solution stays unique
	generate_with_seed : Puzzle, U64 -> Puzzle
	generate_with_seed = |solved, seed| {
		clues = solved.cells.map_with_index(
			|_, index| {
				pos = (index.rem_by(solved.width), index.div_by(solved.width))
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

	# a fully solved grid with random cell states
	random_solved : U64, U64, U64 -> Puzzle
	random_solved = |width, height, seed| {
		{
			width: width,
			height: height,
			cells: random_cells(width * height, seed),
			clues: [],
			rules: [NeighbourCount],
		}
	}
}

# linear congruential generator; the 2^31 modulus keeps the product inside U64
next : U64 -> (U64, U64)
next = |seed| {
	value = (seed.rem_by(2147483648) * 1103515245 + 12345).rem_by(2147483648)
	(value, value)
}

random_cells = |count, seed| {
	if count == 0 {
		[]
	} else {
		(value, next_seed) = next(seed)
		state = if value.rem_by(2) == 0 {
			Shaded
		} else {
			Unshaded
		}
		List.prepend(random_cells(count - 1, next_seed), { state: state })
	}
}

# take elements out of the list one by one in a random order
shuffle : List(a), U64 -> (List(a), U64)
shuffle = |items, seed| {
	if items.is_empty() {
		([], seed)
	} else {
		(value, next_seed) = next(seed)
		index = value.rem_by(items.len())
		item = items.get(index) ?? crash "shuffle index out of bounds"
		(shuffled, final_seed) = shuffle(items.drop_swap(index), next_seed)
		(List.prepend(shuffled, item), final_seed)
	}
}

# try every clue once in random order: a clue that breaks uniqueness now can
# only break it more once other clues are removed, so a single pass is enough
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

# the generated puzzle keeps exactly one solution
expect Solver.solve(Generator.generate_with_seed(solved, 1)).len() == 1

# the same seed generates the same puzzle
expect Generator.generate_with_seed(solved, 1) == Generator.generate_with_seed(solved, 1)

# minimising keeps the clues a solver actually needs
expect !Generator.generate_with_seed(solved, 1).clues.is_empty()

# every remaining clue is needed for uniqueness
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

expect minimal

# a random solved state has no unknown cells and keeps the requested shape
expect Generator.random_solved(3, 3, 7).cells.all(|cell| cell.state != Unknown)
expect Generator.random_solved(3, 3, 7).width == 3
expect Generator.random_solved(3, 3, 7).height == 3

# different seeds give different grids
expect Generator.random_solved(3, 3, 7) != Generator.random_solved(3, 3, 8)
