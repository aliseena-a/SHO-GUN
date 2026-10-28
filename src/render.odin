package sho_gun

import fmt "core:fmt"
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
		if game.assets_loaded {
			draw_centered_text("Assets loaded", WINDOW_HEIGHT - 34, 18, rl.GREEN)
		} else {
			draw_centered_text("Asset loading failed", WINDOW_HEIGHT - 34, 18, rl.RED)
		}
	case .TUTORIAL:
		draw_centered_text("TUTORIAL", 110, 42, rl.RAYWHITE)
		draw_centered_text("A/D: MOVE   SPACE: JUMP   LEFT CLICK: SHOOT + RECOIL", 200, 24, rl.LIGHTGRAY)
	case .PAUSED:
		draw_centered_text("GAME PAUSED", 200, 40, rl.RAYWHITE)
		draw_centered_text("Press M/Enter to resume, ESC to exit", 270, 20, rl.SKYBLUE)
	case .PLAYING:
		shake_x, shake_y: i32
		if game.shake_timer > 0 {
			shake_magnitude := i32(max(1, int(game.shake_strength * game.shake_timer / SCREEN_SHAKE_DURATION)))
			shake_x = rl.GetRandomValue(-shake_magnitude, shake_magnitude)
			shake_y = rl.GetRandomValue(-shake_magnitude, shake_magnitude)
		}
		camera := rl.Camera2D{
			offset = rl.Vector2{
				f32(WINDOW_WIDTH) / 2 + f32(shake_x),
				f32(WINDOW_HEIGHT) / 2 + f32(shake_y),
			},
			target = rl.Vector2{f32(WINDOW_WIDTH) / 2, f32(WINDOW_HEIGHT) / 2},
			zoom   = 1,
		}
		// Shake the game world while keeping menus and screen UI steady.
		rl.BeginMode2D(camera)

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

		player_health_text := fmt.ctprintf("Health = {}", game.player.health)
		player_health_text_x :=
			i32(game.player.position.x + f32(PLAYER_WIDTH) / 2) -
			rl.MeasureText(player_health_text, 18) / 2
		rl.DrawText(
			player_health_text,
			player_health_text_x,
			i32(game.player.position.y) - 22,
			18,
			rl.RAYWHITE,
		)

		shotgun_anchor := rl.Vector2{
			game.player.position.x + f32(PLAYER_WIDTH) / 2,
			game.player.position.y + f32(PLAYER_HEIGHT) / 2,
		}
		if game.shotgun.texture.id != 0 {
			rl.DrawTexturePro(
				game.shotgun.texture,
				rl.Rectangle{0, 0, f32(game.shotgun.texture.width), f32(game.shotgun.texture.height)},
				rl.Rectangle{shotgun_anchor.x, shotgun_anchor.y, 78, 20},
				rl.Vector2{0, 10},
				game.shotgun.angle_degrees,
				rl.WHITE,
			)
		}

		// Draw active projectiles.
		for projectile in game.projectiles {
			rl.DrawCircleV(projectile.position, projectile.radius, rl.ORANGE)
		}

		// Draw the impact animation frame for each recent terrain collision.
		for impact in game.impacts {
			if game.impact_texture.id == 0 {
				break
			}
			frame_index := min(int(impact.elapsed * IMPACT_ANIMATION_FPS), IMPACT_FRAME_COUNT - 1)
			rl.DrawTexturePro(
				game.impact_texture,
				rl.Rectangle{
					f32(frame_index * IMPACT_FRAME_WIDTH),
					0,
					f32(IMPACT_FRAME_WIDTH),
					f32(IMPACT_FRAME_HEIGHT),
				},
				rl.Rectangle{
					impact.position.x - 24,
					impact.position.y - 24,
					48,
					48,
				},
				rl.Vector2{0, 0},
				0,
				rl.WHITE,
			)
		}

		for enemy in game.enemies {
			rl.DrawRectangleRec(
				rl.Rectangle{enemy.position.x, enemy.position.y, 26, 30},
				rl.RED,
			)
			health_text := fmt.ctprintf("Health = {:.1f}", enemy.health)
			health_text_x := i32(enemy.position.x + 13) - rl.MeasureText(health_text, 18) / 2
			speed_text := fmt.ctprintf("Speed = {:.1f}", enemy.speed)
			speed_text_x := i32(enemy.position.x + 13) - rl.MeasureText(speed_text, 18) / 2
			rl.DrawText(health_text, health_text_x, i32(enemy.position.y) - 42, 18, rl.RAYWHITE)
			rl.DrawText(speed_text, speed_text_x, i32(enemy.position.y) - 22, 18, rl.RAYWHITE)
		}

		rl.EndMode2D()
	}
}
