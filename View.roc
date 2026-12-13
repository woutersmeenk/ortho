import Puzzle

View :: [].{
	to_svg : Puzzle -> Str
	to_svg = |puzzle| {
		stroke_width = 0.08
		stroke_grey = 20
		stroke_color = "rgb(${stroke_grey.to_str()}%, ${stroke_grey.to_str()}%, ${stroke_grey.to_str()}%)"
		font_size = 0.8
		# half the stroke lies outside the grid, so grow the viewBox to keep it
		min = 0 - stroke_width / 2
		view_width = puzzle.width.to_dec() + stroke_width
		view_height = puzzle.height.to_dec() + stroke_width
		rects = puzzle.cells.map_with_index(
			|cell, index| {
				pos = puzzle.cell_index_to_pos(index)
				x = pos.x.to_dec()
				y = pos.y.to_dec()
				fill = match cell.state {
					Shaded => "black"
					Unshaded => "grey"
					Unknown => "white"
				}
				\\  <rect x="${x.to_str()}" y="${y.to_str()}" width="1" height="1"
				\\    fill="${fill}" stroke="${stroke_color}" stroke-width="${stroke_width.to_str()}"/>
			},
		)
		texts = puzzle.clues.map(
			|clue| {
				x = clue.pos.x.to_dec() + 0.5
				y = clue.pos.y.to_dec() + 0.5
				state = puzzle.cell_at(clue.pos).state
				fill = match state {
					Shaded => "white"
					Unshaded | Unknown => "black"
				}
				number = match clue.type {
					Filled(n) => n.to_str()
				}
				\\  <text x="${x.to_str()}" y="${y.to_str()}" font-size="${font_size.to_str()}"
				\\    font-family="monospace" text-anchor="middle" dominant-baseline="central"
				\\    fill="${fill}">${number}</text>
			},
		)
		\\<svg xmlns="http://www.w3.org/2000/svg"
		\\  viewBox="${min.to_str()} ${min.to_str()} ${view_width.to_str()} ${view_height.to_str()}">
		\\${Str.join_with(rects.concat(texts), "\n")}
		\\</svg>
	}
}
