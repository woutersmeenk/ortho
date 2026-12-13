import Puzzle
import Validator exposing [is_valid]

Solver :: [].{
	Strategy : [FillClues, ConnectShaded, BruteForce]

	default_strategies : List(Strategy)
	default_strategies = [FillClues, BruteForce]

	solve : Puzzle, List(Strategy) -> [Solution(Puzzle, List(Strategy)), MultipleSolutions, NoSolution]
	solve = |puzzle, strategies|
		match search(puzzle, { strategies, used_strategies: [] }) {
			[] => NoSolution
			[(found, used_strategies)] => Solution(found, used_strategies)
			[_, _, ..] => MultipleSolutions
		}

	# steps are deductions only: a guessing strategy can pick a branch that dead-ends
	next_steps : Puzzle, List(Strategy) -> List(Puzzle)
	next_steps = |puzzle, strategies|
		match step_next(puzzle, strategies) {
			Err(NoStep) => [puzzle]
			Ok(next) => [puzzle].concat(next_steps(next, strategies))
		}
}

# at most two solutions, each with the distinct strategies that reached it
search : Puzzle, { strategies : List(Strategy), used_strategies : List(Strategy) } -> List((Puzzle, List(Strategy)))
search = |puzzle, { strategies, used_strategies }|
	if puzzle.cells.all(|cell| cell.state != Unknown) {
		if (is_valid(puzzle)) [(puzzle, used_strategies)] else []
	} else {
		match strategies {
			[] => []
			[strategy, .. as other_strategies] => {
				candidates = match strategy {
					BruteForce => brute_force(puzzle)
					FillClues => fill_clue(puzzle)
					ConnectShaded => connect_shaded(puzzle)
				}

				if candidates.is_empty() {
					search(puzzle, { strategies: other_strategies, used_strategies })
				} else {
					next_used = if used_strategies.contains(strategy) {
						used_strategies
					} else {
						used_strategies.append(strategy)
					}
					candidates.fold(
						[],
						|found, candidate| {
							if found.len() == 2 {
								found
							} else {
								found.concat(
									search(candidate, { strategies, used_strategies: next_used }),
								).take_first(2)
							}
						},
					)
				}
			}
		}
	}

# the first strategy that can change the puzzle wins; the rest are only tried
# when it cannot continue
brute_force : Puzzle -> List(Puzzle)
brute_force = |puzzle|
	match puzzle.cells.find_first_index(|cell| cell.state == Unknown) {
		Err(NotFound) => []
		Ok(index) =>
			[Shaded, Unshaded]
				.map(
					|state| {
						cells = puzzle.cells.set(index, { state: state }) ?? crash "Solver.brute_force: unknown index ${index.to_str()}"
						{ ..puzzle, cells }
					},
				)
				.keep_if(is_valid)
	}

# the first clue that forces a fill; search restarts and picks the next one
fill_clue : Puzzle -> List(Puzzle)
fill_clue = |puzzle|
	puzzle.clues.fold_until(
		[],
		|_, clue| {
			match clue.type {
				Filled(expected) => {
					positions = puzzle.neighbourhood(clue.pos)
					unknowns = positions.keep_if(|pos| puzzle.cell_at(pos).state == Unknown)
					blacks = positions.count_if(|pos| puzzle.cell_at(pos).state == Shaded)
					fill = |state| {
						cells = puzzle.cells.map_with_index(
							|cell, index| {
								pos = { x: index.rem_by(puzzle.width), y: index.div_by(puzzle.width) }
								if cell.state == Unknown and positions.contains(pos) {
									{ state: state }
								} else {
									cell
								}
							},
						)
						[{ ..puzzle, cells }].keep_if(is_valid)
					}
					if unknowns.is_empty() {
						Continue([])
					} else if blacks + unknowns.len() == expected {
						Break(fill(Shaded))
					} else if blacks == expected {
						Break(fill(Unshaded))
					} else {
						Continue([])
					}
				}
			}
		},
	)

# all shaded cells must connect: a blob whose only exit is one unknown cell
# must grow through it, since every other neighbour is unshaded for good
connect_shaded : Puzzle -> List(Puzzle)
connect_shaded = |puzzle| {
	shaded = puzzle.cells
		.map_with_index(|cell, index| { state: cell.state, index })
		.keep_if(|cell| cell.state == Shaded)
		.map(|cell| { x: cell.index.rem_by(puzzle.width), y: cell.index.div_by(puzzle.width) })
	components = shaded_components(puzzle, shaded, [], [])
	if components.len() < 2 or !puzzle.rules.contains(ShadedConnected) {
		[]
	} else {
		forced = components.fold(
			[],
			|acc, component| {
				exits = component.fold(
					[],
					|found, pos| {
						orthogonal(puzzle, pos).fold(
							found,
							|unique, next| {
								if puzzle.cell_at(next).state == Unknown and !unique.contains(next) {
									unique.append(next)
								} else {
									unique
								}
							},
						)
					},
				)
				if exits.len() == 1 {
					acc.concat(exits.keep_if(|pos| !acc.contains(pos)))
				} else {
					acc
				}
			},
		)
		if forced.is_empty() {
			[]
		} else {
			cells = forced.fold(
				puzzle.cells,
				|current, pos| {
					index = pos.y * puzzle.width + pos.x
					current.set(index, { state: Shaded }) ?? crash "Solver.connect_shaded: clue outside grid"
				},
			)
			[{ ..puzzle, cells }].keep_if(is_valid)
		}
	}
}

orthogonal : Puzzle, Puzzle.CellPos -> List(Puzzle.CellPos)
orthogonal = |puzzle, pos|
	puzzle.neighbourhood(pos).keep_if(
		|next| next != pos and (next.x == pos.x or next.y == pos.y),
	)

shaded_components : Puzzle, List(Puzzle.CellPos), List(Puzzle.CellPos), List(List(Puzzle.CellPos)) -> List(List(Puzzle.CellPos))
shaded_components = |puzzle, remaining, seen, acc|
	match remaining {
		[] => acc
		[pos, .. as rest] =>
			if seen.contains(pos) {
				shaded_components(puzzle, rest, seen, acc)
			} else {
				component = shaded_component(puzzle, [pos], [pos])
				shaded_components(puzzle, rest, seen.concat(component), acc.append(component))
			}
	}

shaded_component : Puzzle, List(Puzzle.CellPos), List(Puzzle.CellPos) -> List(Puzzle.CellPos)
shaded_component = |puzzle, pending, seen|
	match pending.last() {
		Err(ListWasEmpty) => seen
		Ok(pos) => {
			fresh = orthogonal(puzzle, pos).keep_if(
				|next| puzzle.cell_at(next).state == Shaded and !seen.contains(next),
			)
			shaded_component(puzzle, pending.drop_last(1).concat(fresh), seen.concat(fresh))
		}
	}

# first strategy that can change the puzzle; a change restarts from the first
# brute force ends the steps: it guesses, and a step should be a forced deduction
step_next : Puzzle, List(Strategy) -> Try(Puzzle, [NoStep])
step_next = |puzzle, strategies|
	match strategies {
		[] => Err(NoStep)
		[BruteForce, ..] => Err(NoStep)
		[FillClues, .. as rest] =>
			match fill_clue(puzzle).first() {
				Ok(next) => Ok(next)
				Err(ListWasEmpty) => step_next(puzzle, rest)
			}
		[ConnectShaded, .. as rest] =>
			match connect_shaded(puzzle).first() {
				Ok(next) => Ok(next)
				Err(ListWasEmpty) => step_next(puzzle, rest)
			}
	}

# ...
# 66.
# ...
# Solution:
unsolved : Puzzle
unsolved = {
	width: 3,
	height: 3,
	cells: List.repeat({ state: Unknown }, 9),
	clues: [
		{ type: Filled(6), pos: { x: 0, y: 1 } },
		{ type: Filled(6), pos: { x: 1, y: 1 } },
	],
	rules: [NeighbourCount],
}

solved : Puzzle
solved = {
	..unsolved,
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
}

## partial puzzle can still be satisfied
expect is_valid(unsolved) == Bool.True

## deduction alone solves the puzzle, recorded once despite repeated use
expect Solver.solve(unsolved, [FillClues]) == Solution(solved, [FillClues])

## brute force alone still finds the solution
expect Solver.solve(unsolved, [BruteForce]) == Solution(solved, [BruteForce])

## brute force first never hands control to deduction
expect Solver.solve(unsolved, [BruteForce, FillClues]) == Solution(solved, [BruteForce])

## unique solution
expect Solver.solve(unsolved, Solver.default_strategies) == Solution(solved, [FillClues])

## solved input returns itself without using a strategy
expect Solver.solve(solved, Solver.default_strategies) == Solution(solved, [])

## solved input failing the clues has no solutions
expect Solver.solve({ ..solved, clues: [{ type: Filled(9), pos: { x: 1, y: 1 } }] }, Solver.default_strategies) == NoSolution

empty_clues : Puzzle
empty_clues = {
	width: 1,
	height: 1,
	cells: [{ state: Unknown }],
	clues: [],
	rules: [NeighbourCount],
}

## no clues gives every cell state
expect Solver.solve(empty_clues, Solver.default_strategies) == MultipleSolutions

mixed : Puzzle
mixed = {
	width: 2,
	height: 1,
	cells: [{ state: Shaded }, { state: Unknown }],
	clues: [],
	rules: [NeighbourCount],
}

## unknown cells are filled around known ones
expect Solver.solve(mixed, Solver.default_strategies) == MultipleSolutions

white_fill : Puzzle
white_fill = {
	width: 2,
	height: 1,
	cells: [{ state: Shaded }, { state: Unknown }],
	clues: [{ type: Filled(1), pos: { x: 0, y: 0 } }],
	rules: [NeighbourCount],
}

## a clue already met by its blacks marks the unknowns white
expect Solver.solve(white_fill, [FillClues]) == Solution(
	{ ..white_fill, cells: [{ state: Shaded }, { state: Unshaded }] },
	[FillClues],
)

bridge : Puzzle
bridge = {
	width: 3,
	height: 3,
	cells: [
		{ state: Unshaded },
		{ state: Shaded },
		{ state: Unshaded },
		{ state: Unshaded },
		{ state: Unknown },
		{ state: Unshaded },
		{ state: Unshaded },
		{ state: Shaded },
		{ state: Unshaded },
	],
	clues: [],
	rules: [ShadedConnected, NeighbourCount],
}

bridge_connected : Puzzle
bridge_connected = {
	..bridge,
	cells: [
		{ state: Unshaded },
		{ state: Shaded },
		{ state: Unshaded },
		{ state: Unshaded },
		{ state: Shaded },
		{ state: Unshaded },
		{ state: Unshaded },
		{ state: Shaded },
		{ state: Unshaded },
	],
}

two_exits : Puzzle
two_exits = {
	..bridge,
	cells: [
		{ state: Unknown },
		{ state: Shaded },
		{ state: Unknown },
		{ state: Unshaded },
		{ state: Unshaded },
		{ state: Unshaded },
		{ state: Unknown },
		{ state: Shaded },
		{ state: Unknown },
	],
}

## a shared unknown exit between two blobs is forced shaded
expect connect_shaded(bridge) == [bridge_connected]

## step_next reaches the connectivity strategy
expect step_next(bridge, [ConnectShaded]) == Ok(bridge_connected)

## two possible exits leave the unknowns alone
expect connect_shaded(two_exits) == []

## without the connectivity rule no cell is forced
expect connect_shaded({ ..bridge, rules: [NeighbourCount] }) == []

## one connected blob has nothing to force
expect connect_shaded({ ..solved, rules: [ShadedConnected] }) == []

## conflicting clue removes all solutions
expect Solver.solve(
	{
		..unsolved,
		clues: unsolved.clues.append({ type: Filled(0), pos: { x: 0, y: 2 } }),
	},
	Solver.default_strategies,
) == NoSolution

## removing a clue leaves multiple solutions
expect Solver.solve({ ..unsolved, clues: [{ type: Filled(6), pos: { x: 0, y: 1 } }] }, Solver.default_strategies) == MultipleSolutions

example : Puzzle
example = {
	width: 2,
	height: 2,
	cells: List.repeat({ state: Unknown }, 4),
	clues: [
		{ type: Filled(3), pos: { x: 0, y: 0 } },
		{ type: Filled(3), pos: { x: 1, y: 0 } },
		{ type: Filled(3), pos: { x: 0, y: 1 } },
		{ type: Filled(3), pos: { x: 1, y: 1 } },
	],
	rules: [NeighbourCount],
}

## no strategy can make progress on this puzzle
expect Solver.solve(example, []) == NoSolution

## deduction cannot continue, so brute force takes over
expect Solver.solve(example, Solver.default_strategies) == MultipleSolutions

## steps never guess, so a brute force only list gives no steps
expect Solver.next_steps(empty_clues, [BruteForce]) == [empty_clues]

## brute force stops the steps even after a strategy that made no progress
expect Solver.next_steps(example, [FillClues, BruteForce]) == [example]
