import Puzzle
import Solver
import rand.Random
import pf.Random as Pf exposing [seed_u32!]

Generator :: [].{
	generate! : Puzzle, List(Solver.Strategy) => Try(Puzzle, _)
	generate! = |solved, strategies| {
		Ok(generate_with_seed(solved, { seed: seed_u32!()?, strategies })?)
	}

	generate_with_seed : Puzzle, { seed : U32, strategies : List(Solver.Strategy) } -> Try(Puzzle, [NotUnique])
	generate_with_seed = |solved, { seed, strategies }| {
		clues = solved.cells.map_with_index(
			|_, index| {
				pos = solved.cell_index_to_pos(index)
				shaded =
					solved.neighbourhood(pos).count_if(|p| solved.cell_at(p).state == Shaded)
				{ type: Filled(shaded), pos: pos }
			},
		)
		clued = {
			..solved,
			cells: List.repeat({ state: Unknown }, solved.cells.len()),
			clues: clues,
		}
		requires_all = strategies.len() > 1 and !strategies.contains(BruteForce)
		if is_unique(clued, strategies) {
			minimized = minimize(clued, { state: Random.seed(seed), strategies })
			if !requires_all or is_all_needed(minimized, strategies) {
				Ok(minimized)
			} else {
				Err(NotUnique)
			}
		} else {
			Err(NotUnique)
		}
	}

	## a grid with random cell states
	random_fill : { width : U64, height : U64, seed : U32 } -> Puzzle
	random_fill = |{ width, height, seed }| {
		cell_generator : Random.Generator(Puzzle.Cell)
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
		{ width, height, cells, clues: [], rules: [NeighbourCount, ShadedConnected] }
	}
}

## a puzzle with exactly one solution
is_unique : Puzzle, List(Solver.Strategy) -> Bool
is_unique = |puzzle, strategies|
	match Solver.solve(puzzle, strategies) {
		Solution(_, _) => Bool.True
		MultipleSolutions | NoSolution => Bool.False
	}

## no strategy in the list solves the puzzle on its own
is_all_needed : Puzzle, List(Solver.Strategy) -> Bool
is_all_needed = |puzzle, strategies|
	strategies.all(|strategy| !is_unique(puzzle, [strategy]))

## try every clue once in random order: a clue that breaks uniqueness now can
## only break it more once other clues are removed, so a single pass is enough
minimize : Puzzle, { state : Random.State, strategies : List(Solver.Strategy) } -> Puzzle
minimize = |puzzle, { state, strategies }| {
	{ value: clues, .. } = Random.step(state, Random.shuffle(puzzle.clues))
	clues.fold(
		puzzle,
		|current, clue| {
			candidate = { ..current, clues: current.clues.keep_if(|c| c.pos != clue.pos) }
			if is_unique(candidate, strategies) {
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
	rules: [NeighbourCount, ShadedConnected],
}

generated : Try(Puzzle, [NotUnique])
generated = Generator.generate_with_seed(solved, { seed: 1, strategies: Solver.default_strategies })

## the generated puzzle keeps exactly one solution
expect {
	puzzle = generated?
	is_unique(puzzle, Solver.default_strategies)
}

fill_clues_generated : Try(Puzzle, [NotUnique])
fill_clues_generated = Generator.generate_with_seed(solved, { seed: 1, strategies: [FillClues] })

## a puzzle can be generated that solves with fill clues alone
expect {
	puzzle = fill_clues_generated?
	is_unique(puzzle, [FillClues])
}

brute_force_generated : Try(Puzzle, [NotUnique])
brute_force_generated = Generator.generate_with_seed(solved, { seed: 1, strategies: [BruteForce] })

## a puzzle can be generated that solves with brute force alone
expect {
	puzzle = brute_force_generated?
	is_unique(puzzle, [BruteForce])
}

## no strategies cannot solve the generated puzzle
expect Generator.generate_with_seed(solved, { seed: 1, strategies: [] }) == Err(NotUnique)

## a finished puzzle needs no strategy
expect !is_all_needed(solved, [FillClues, ConnectShaded])

## a strategy that solves the puzzle alone is not needed
expect !is_all_needed(solved, [FillClues])

## minimising keeps the clues a solver actually needs
expect {
	puzzle = generated?
	!puzzle.clues.is_empty()
}

## every clue counts the shaded neighbours in the solution
expect {
	puzzle = generated?
	puzzle.clues.all(
		|clue|
			match clue.type {
				Filled(count) =>
					count == solved.neighbourhood(clue.pos).count_if(
						|pos| solved.cell_at(pos).state == Shaded,
					)
			},
	)
}

## every remaining clue is needed for uniqueness
expect {
	puzzle = generated?
	puzzle.clues.all(
		|clue| {
			fewer = { ..puzzle, clues: puzzle.clues.keep_if(|c| c.pos != clue.pos) }
			!is_unique(fewer, Solver.default_strategies)
		},
	)
}

## every clue is needed when only fill clues are used
expect {
	puzzle = fill_clues_generated?
	puzzle.clues.all(
		|clue| {
			fewer = { ..puzzle, clues: puzzle.clues.keep_if(|c| c.pos != clue.pos) }
			!is_unique(fewer, [FillClues])
		},
	)
}

## a solved state whose clues cannot be unique is rejected
expect Generator.generate_with_seed(
	Generator.random_fill({ width: 2, height: 2, seed: 32581 }),
	{ seed: 1235, strategies: Solver.default_strategies },
) == Err(NotUnique)

random_puzzle : Puzzle
random_puzzle = Generator.random_fill({ width: 3, height: 3, seed: 7 })

## a random solved state has no unknown cells
expect random_puzzle.cells.all(|cell| cell.state != Unknown)

## a random solved state keeps the requested width
expect random_puzzle.width == 3

## a random solved state keeps the requested height
expect random_puzzle.height == 3

## different seeds give different grids
expect random_puzzle != Generator.random_fill({ width: 3, height: 3, seed: 8 })
