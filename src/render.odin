package sho_gun

import rl "vendor:raylib"

draw_centered_text :: proc(text: cstring, y, font_size: i32, color: rl.Color) {
	x := (WINDOW_WIDTH - rl.MeasureText(text, font_size)) / 2
	rl.DrawText(text, x, y, font_size, color)
}

render_game :: proc(game: Game) {
	rl.BeginDrawing()
	defer rl.EndDrawing()

	rl.ClearBackground(rl.Color{18, 20, 29, 255})
	switch game.state {
	case .TITLE:
		draw_centered_text("SHO-GUN", 150, 56, rl.RAYWHITE)
		if game.menu_selection == 0 {
			draw_centered_text("> START GAME", 320, 24, rl.SKYBLUE)
			draw_centered_text("  TUTORIAL", 360, 24, rl.LIGHTGRAY)
		} else {
			draw_centered_text("  START GAME", 320, 24, rl.LIGHTGRAY)
			draw_centered_text("> TUTORIAL", 360, 24, rl.SKYBLUE)
		}
	case .TUTORIAL:
		draw_centered_text("TUTORIAL", 110, 42, rl.RAYWHITE)
		draw_centered_text("I'M GOING TO ADD MORE CONTENT HERE", 200, 24, rl.LIGHTGRAY)
	case .PAUSED:
		draw_centered_text("GAME PAUSED", 200, 40, rl.RAYWHITE)
		draw_centered_text("Press M/Enter to resume, ESC to exit", 270, 20, rl.SKYBLUE)
	case .PLAYING:

		// Draw platforms
		for platform in game.platforms {
			rl.DrawRectangleRec(
				rl.Rectangle{
					platform.position.x,
					platform.position.y,
					platform.size.x,
					platform.size.y,
				},
				rl.Color{100, 106, 122, 255},
			)
		}

		// Draw player
		rl.DrawRectangleRec(
			rl.Rectangle{
				game.player.position.x,
				game.player.position.y,
				f32(PLAYER_WIDTH),
				f32(PLAYER_HEIGHT),
			},
			rl.SKYBLUE,
		)

		for enemy in game.enemies {
			rl.DrawRectangleRec(
				rl.Rectangle{enemy.position.x, enemy.position.y, 26, 30},
				rl.RED,
			)
		}
	}
}
