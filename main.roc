app [main!] {
	pf: platform "https://github.com/roc-lang/basic-cli/releases/download/0.28.1/7brgwR8YUqfeGrkdfF1V4GPPN7DnP7ftqub9KcrTEZtr.tar.zst",
	rand: "https://github.com/kili-ilo/roc-random/releases/download/0.9.3/HoULZB8QzktiNPYSe9myzy9JQzm1nMbjDPVWoA63QpVf.tar.zst",
}

import Puzzle
import Solver
import View
import Generator
import pf.Path
import pf.Random exposing [seed_u32!]
import pf.Stdout

## number of A4 sheets to generate
sheet_count = 5

strategies = [FillClues, ConnectShaded]

Generated : {
	puzzle : Puzzle,
	base_seed : U32,
	seed_attempts : U32,
	name : Str,
	strategy_list : List(Solver.Strategy),
}

PuzzleSet : { small : Generated, medium : Generated, big : Generated }

## '#' is a shaded cell, every other byte is a background cell
star_cell : U8 -> Puzzle.Cell
star_cell = |byte| if byte == '#' {
	{ state: Shaded }
} else {
	{ state: Unshaded }
}

## the fixed 9x9 filled grid: an unshaded five-pointed star inside a shaded border
star : Puzzle
star = {
	width: 9,
	height: 9,
	cells: List.join(
		[
			"####.####",
			"####.####",
			"####.####",
			"###...###",
			"#.......#",
			"###...###",
			"##..#..##",
			"#..###..#",
			"#########",
		].map(|row| row.to_utf8().map(star_cell)),
	),
	clues: [],
	rules: [NeighbourCount, ShadedConnected],
}

## every row of the star grid has exactly one cell per column
expect star.cells.len() == star.width * star.height

## retry seeds until the filled grid gives a puzzle for these strategies
find_puzzle! : {
	name : Str,
	fill_grid : U32 -> Puzzle,
	strategy_list : List(Solver.Strategy),
	fill_count : U32,
	seeds_per_fill : U32,
} => Try(Generated, _)
find_puzzle! = |{ name, fill_grid, strategy_list, fill_count, seeds_per_fill }| {
	seed = seed_u32!()?
	Stdout.line!("${name}: seed ${seed.to_str()}")?
	var $seed_attempts = 0.U32
	$result : Try(Puzzle, _) # TODO: Why is this needed?
	var $result = Err(NoPuzzleFound)
	for fill_attempt in 0..<fill_count {
		filled = fill_grid(seed + fill_attempt)
		for attempt in 0..<seeds_per_fill {
			$seed_attempts = $seed_attempts + 1
			match Generator.generate_with_seed(filled, { seed: seed + $seed_attempts, strategies: strategy_list }) {
				Ok(puzzle) => {
					Stdout.write!(".")?
					$result = if $result.is_err() {
						Ok(puzzle)
					} else {
						minimize_clues = |old_puzzle| {
							if puzzle.clues.len() < old_puzzle.clues.len() {
								puzzle
							} else {
								old_puzzle
							}
						}
						$result.map_ok(minimize_clues)
					}
				}
				Err(NotUnique) => {
					Stdout.write!("x")?
					if attempt == 0 {
						# Don't try again because it is likely a problem with the filled grid
						break
					}
				}
			}
		}
	}
	Stdout.line!("")?
	$result.map_ok(
		|puzzle| {
			{
				puzzle: puzzle,
				base_seed: seed,
				seed_attempts: $seed_attempts,
				name,
				strategy_list,
			}
		},
	)
}

make_puzzle_set! : () => Try(PuzzleSet, _)
make_puzzle_set! = || {
	small = find_puzzle!({
		name: "3x3",
		fill_grid: |s| Generator.random_fill({ width: 3, height: 3, seed: s }),
		strategy_list: [FillClues],
		fill_count: 100,
		seeds_per_fill: 10,
	})?
	medium = find_puzzle!({
		name: "4x4",
		fill_grid: |s| Generator.random_fill({ width: 4, height: 4, seed: s }),
		strategy_list: strategies,
		fill_count: 5000,
		seeds_per_fill: 100,
	})?
	big = find_puzzle!({
		name: "9x9 star",
		fill_grid: |_| star,
		strategy_list: strategies,
		fill_count: 1,
		seeds_per_fill: 50,
	})?
	Ok({ small, medium, big })
}

## one A5 page: the three puzzles and a page number
puzzle_page : U32, PuzzleSet -> Str
puzzle_page = |page_number, { small, medium, big }| {
	\\<div class="a5">
	\\  <h1 class="title"><span class="yellow">Licht</span> in het donker</h1>
	\\  <div class="rules">
	\\    <span class="green">Kleur sommige vakjes.</span>
	\\    <span class="red">Een vakje met een getal geeft aan hoeveel van zijn buurvakjes en zichzelf gekleurd zijn, ook diagonaal.</span>
	\\    <span class="green">Gekleurde vakjes vormen één geheel via de zijkanten, niet diagonaal.</span>
	\\  </div>
	\\  <div class="pair">
	\\    <div class="small">${View.to_svg(small.puzzle)}</div>
	\\    <div class="medium">${View.to_svg(medium.puzzle)}</div>
	\\  </div>
	\\  <div class="star">${View.to_svg(big.puzzle)}</div>
	\\  <div class="puzzle-set">${page_number.to_str()}</div>
	\\</div>
}

## one A4 landscape sheet: two A5 pages with a cut line in the middle
sheet_html : { sheet_number : U32, left : PuzzleSet, right : PuzzleSet } -> Str
sheet_html = |{ sheet_number, left, right }| {
	left_page = (sheet_number * 2) - 1
	right_page = sheet_number * 2
	\\<!doctype html>
	\\<html>
	\\  <head>
	\\    <meta charset="utf-8">
	\\    <title>puzzle ${sheet_number.to_str()}</title>
	\\    <style>
	\\      @page { size: A4 landscape; margin: 0; }
	\\      body { margin: 0; font-family: monospace; }
	\\      .sheet { width: 297mm; height: 210mm; display: flex; }
	\\      .a5 { width: 148.5mm; height: 210mm; box-sizing: border-box; padding: 8mm; position: relative; display: flex; flex-direction: column; align-items: center; justify-content: center; }
	\\      .a5 + .a5 { border-left: 0.2mm dotted #e8e8e8; }
	\\      .title { font-size: 24pt; margin: 0 0 8mm; }
	\\      .yellow { color: #ffd412; }
	\\      .green { color: #007549; }
	\\      .red { color: #e62c31; }
	\\      .rules { font-size: 9pt; line-height: 1.35; text-align: center; }
	\\      .pair { margin-top: 4mm; display: flex; align-items: flex-end; justify-content: center; gap: 16mm; }
	\\      .small { width: 33mm; height: 33mm; }
	\\      .medium { width: 44mm; height: 44mm; }
	\\      .star { width: 105mm; height: 105mm; margin-top: 6mm; }
	\\      .puzzle-set { position: absolute; bottom: 10mm; right: 10mm; font-size: 6pt; color: #ddd; }
	\\      svg { width: 100%; height: 100%; }
	\\    </style>
	\\  </head>
	\\  <body>
	\\    <div class="sheet">
	\\${puzzle_page(left_page, left)}
	\\${puzzle_page(right_page, right)}
	\\    </div>
	\\  </body>
	\\</html>
}

## the deduction steps of one A5 page, headed by its page number
steps_page : U32, PuzzleSet -> Str
steps_page = |page_number, { small, medium, big }| {
	sections = [small, medium, big].map(
		|{ name, puzzle, base_seed, seed_attempts, strategy_list }| {
			steps = Solver.next_steps(puzzle, strategy_list).map(View.to_svg)
			\\<h2>${name}</h2>
			\\<p>seed ${base_seed.to_str()}, ${seed_attempts.to_str()} attempts</p>
			\\${Str.join_with(steps, "\n")}
		},
	)
	\\<h1>puzzle set ${page_number.to_str()}</h1>
	\\${Str.join_with(sections, "\n")}
}

steps_html : { sheet_number : U32, left : PuzzleSet, right : PuzzleSet } -> Str
steps_html = |{ sheet_number, left, right }| {
	left_page = (sheet_number * 2) - 1
	right_page = sheet_number * 2
	\\<!doctype html>
	\\<html>
	\\  <head>
	\\    <meta charset="utf-8">
	\\    <title>puzzle steps ${sheet_number.to_str()}</title>
	\\    <style>
	\\      body { margin: 10mm; font-family: monospace; }
	\\      svg { width: 50mm; height: 50mm; }
	\\    </style>
	\\  </head>
	\\  <body>
	\\${steps_page(left_page, left)}
	\\${steps_page(right_page, right)}
	\\  </body>
	\\</html>
}

main! : List(_) => Try({}, _)
main! = |_args| {
	Path.create_all!("output")?
	var $sheet_number = 0.U32
	while $sheet_number < sheet_count {
		$sheet_number = $sheet_number + 1
		left = make_puzzle_set!()?
		right = make_puzzle_set!()?
		Path.write_utf8!("output/puzzle${$sheet_number.to_str()}.html", sheet_html({ sheet_number: $sheet_number, left, right }))?
		Path.write_utf8!("output/steps${$sheet_number.to_str()}.html", steps_html({ sheet_number: $sheet_number, left, right }))?
	}
	Ok({})
}
