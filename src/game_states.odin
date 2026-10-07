package sho_gun

import rl "vendor:raylib"

PLAYER_WIDTH :: 30
PLAYER_HEIGHT :: 42
GRAVITY :: 1200.0
JUMP_SPEED :: 520.0

update_game :: proc(game: ^Game, delta_time: f32) {
	switch game.state {
	case .TITLE:
		if rl.IsKeyPressed(.UP) || rl.IsKeyPressed(.W) {
			game.menu_selection = (game.menu_selection + 1) % 2
		}
		if rl.IsKeyPressed(.DOWN) || rl.IsKeyPressed(.S) {
			game.menu_selection = (game.menu_selection + 1) % 2
		}
		if rl.IsKeyPressed(.ENTER) {
			if game.menu_selection == 0 {
				game.state = .PLAYING
			} else {
				game.state = .TUTORIAL
			}
		}
	case .TUTORIAL:
		if rl.IsKeyPressed(.ENTER) || rl.IsKeyPressed(.BACKSPACE) || rl.IsKeyPressed(.ESCAPE) {
			game.state = .TITLE
		}
	case .PLAYING:
		if rl.IsKeyPressed(.M) || rl.IsKeyPressed(.ESCAPE) {
			game.state = .PAUSED
			return
		}

		if rl.IsKeyDown(.A) || rl.IsKeyDown(.LEFT) {
			game.player.position.x -= game.player.speed * delta_time
		}
		if rl.IsKeyDown(.D) || rl.IsKeyDown(.RIGHT) {
			game.player.position.x += game.player.speed * delta_time
		}

		if game.player.grounded && (rl.IsKeyPressed(.SPACE) || rl.IsKeyPressed(.W) || rl.IsKeyPressed(.UP)) {
			game.player.velocity.y = -JUMP_SPEED
			game.player.grounded = false
		}

		// Apply gravity and update player position
		previous_y := game.player.position.y
		game.player.velocity.y += GRAVITY * delta_time
		game.player.position.y += game.player.velocity.y * delta_time
		game.player.grounded = false

		//	 Check for collisions with platforms
		for platform in game.platforms {
			player_bottom := game.player.position.y + f32(PLAYER_HEIGHT) 
			previous_bottom := previous_y + f32(PLAYER_HEIGHT)
			overlaps_horizontally :=
				game.player.position.x + f32(PLAYER_WIDTH) > platform.position.x &&
				game.player.position.x < platform.position.x + platform.size.x
			if overlaps_horizontally &&
			   game.player.velocity.y >= 0 &&
			   previous_bottom <= platform.position.y &&
			   player_bottom >= platform.position.y {
				game.player.position.y = platform.position.y - f32(PLAYER_HEIGHT)
				game.player.velocity.y = 0
				game.player.grounded = true
			}
		}

		// Keep player within window bounds
		if game.player.position.x < 0 {
			game.player.position.x = 0
		}
		if game.player.position.x > f32(WINDOW_WIDTH - PLAYER_WIDTH) {
			game.player.position.x = f32(WINDOW_WIDTH - PLAYER_WIDTH)
		}

		// Update enemies
		for &enemy in game.enemies {
			enemy.position.x += enemy.speed * delta_time
			if enemy.position.x < enemy.left_bound {
				enemy.position.x = enemy.left_bound
				enemy.speed = -enemy.speed
			} else if enemy.position.x > enemy.right_bound {
				enemy.position.x = enemy.right_bound
				enemy.speed = -enemy.speed
			}
		}
	
	case .PAUSED:
		if rl.IsKeyPressed(.M) || rl.IsKeyPressed(.ENTER) || rl.IsKeyPressed(.ESCAPE) {
			game.state = .PLAYING
			return
		}
	}
}
