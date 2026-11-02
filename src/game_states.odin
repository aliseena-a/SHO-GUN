package sho_gun

import math "core:math"
import rl "vendor:raylib"

PLAYER_WIDTH :: 30
PLAYER_HEIGHT :: 42	
PLAYER_SPRITE_FRAME_WIDTH :: 30
PLAYER_SPRITE_FRAME_HEIGHT :: 42
PLAYER_ANIMATION_FPS :: 10.0
PLAYER_RUN_SPEED_THRESHOLD :: 90.0
GRAVITY :: 1200.0
JUMP_SPEED :: 520.0
SHOTGUN_RECOIL_SPEED :: 420.0
RECOIL_HORIZONTAL_DAMPING :: 5.0
PROJECTILE_SPEED :: 700.0
PROJECTILE_RADIUS :: 4.0
SHOTGUN_PELLET_COUNT :: 6
SHOTGUN_SPREAD_DEGREES :: f32(18)
SHOTGUN_BASE_DAMAGE :: 1.0
SHOTGUN_MIN_DAMAGE :: 0.25
SHOTGUN_DAMAGE_FALLOFF_DISTANCE :: 800.0
IMPACT_FRAME_WIDTH :: 64
IMPACT_FRAME_HEIGHT :: 64
IMPACT_FRAME_COUNT :: 13
IMPACT_ANIMATION_FPS :: 24.0
IMPACT_LIFETIME :: f32(IMPACT_FRAME_COUNT) / IMPACT_ANIMATION_FPS
SCREEN_SHAKE_DURATION :: 0.16

// Start or strengthen a brief camera shake.
trigger_screen_shake :: proc(game: ^Game, strength: f32) {
	game.shake_timer = SCREEN_SHAKE_DURATION
	game.shake_strength = max(game.shake_strength, strength)
}

// Lower enemy speed in proportion to its remaining health.
update_enemy_speed :: proc(enemy: ^Enemy) {
	enemy.speed = enemy.base_speed * enemy.health / enemy.max_health
}

// Reduce pellet damage linearly with distance, down to the minimum damage.
shotgun_damage_at_distance :: proc(distance: f32) -> f32 {
	damage := SHOTGUN_BASE_DAMAGE - distance / SHOTGUN_DAMAGE_FALLOFF_DISTANCE
	if damage < SHOTGUN_MIN_DAMAGE {
		return SHOTGUN_MIN_DAMAGE
	}
	return damage
}

// Restore the player, enemies, and projectiles to their starting level state.
reset_level :: proc(game: ^Game) {
	game.player.position = rl.Vector2{70, WINDOW_HEIGHT - 94}
	game.player.health = 3
	game.player.velocity = {}
	game.player.grounded = false
	game.player.damage_cooldown = 0
	game.player.animation_time = 0
	game.player.jump_start_timer = 0
	game.player.animation_row = 0
	game.player.animation_frame = 0
	game.shotgun.angle_degrees = 0
	game.shake_timer = 0
	game.shake_strength = 0
	game.camera_shake_offset = {}
	clear(&game.projectiles)
	clear(&game.impacts)
	clear(&game.enemies)

	append(&game.enemies, Enemy{
		position = rl.Vector2{275, 355},
		speed = 65,
		base_speed = 65,
		health = 6,
		max_health = 6,
		patrol_direction = 1,
		left_bound = 215,
		right_bound = 360,
	})
	append(&game.enemies, Enemy{
		position = rl.Vector2{545, 280},
		speed = 75,
		base_speed = 75,
		health = 6,
		max_health = 6,
		patrol_direction = 1,
		left_bound = 495,
		right_bound = 635,
	})
}

update_game :: proc(game: ^Game, delta_time: f32) {
	if game.shake_timer > 0 {
		game.shake_timer = max(0, game.shake_timer - delta_time)
		if game.shake_timer > 0 {
			shake_magnitude := i32(max(1, int(game.shake_strength * game.shake_timer / SCREEN_SHAKE_DURATION)))
			game.camera_shake_offset = rl.Vector2{
				f32(rl.GetRandomValue(-shake_magnitude, shake_magnitude)),
				f32(rl.GetRandomValue(-shake_magnitude, shake_magnitude)),
			}
		} else {
			game.shake_strength = 0
			game.camera_shake_offset = {}
		}
	}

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
		if rl.IsKeyPressed(.R) {
			reset_level(game)
			return
		}
		if rl.IsKeyPressed(.M) || rl.IsKeyPressed(.ESCAPE) {
			game.state = .PAUSED
			return
		}

		if game.player.damage_cooldown > 0 {
			game.player.damage_cooldown -= delta_time
			if game.player.damage_cooldown < 0 {
				game.player.damage_cooldown = 0
			}
		}

		move_left := rl.IsKeyDown(.A) || rl.IsKeyDown(.LEFT)
		move_right := rl.IsKeyDown(.D) || rl.IsKeyDown(.RIGHT)
		if move_left {
			game.player.position.x -= game.player.speed * delta_time
		}
		if move_right {
			game.player.position.x += game.player.speed * delta_time
		}

		// Apply and gradually damp horizontal recoil.
		game.player.position.x += game.player.velocity.x * delta_time
		game.player.velocity.x *= max(0, 1 - RECOIL_HORIZONTAL_DAMPING * delta_time)

		if game.player.grounded && (rl.IsKeyPressed(.SPACE) || rl.IsKeyPressed(.W) || rl.IsKeyPressed(.UP)) {
			game.player.velocity.y = -JUMP_SPEED
			game.player.grounded = false
			game.player.jump_start_timer = 0.12
		}
		if game.player.jump_start_timer > 0 {
			game.player.jump_start_timer = max(0, game.player.jump_start_timer - delta_time)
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
			if game.player.velocity.x < 0 {
				game.player.velocity.x = 0
			}
		}
		if game.player.position.x > f32(WINDOW_WIDTH - PLAYER_WIDTH) {
			game.player.position.x = f32(WINDOW_WIDTH - PLAYER_WIDTH)
			if game.player.velocity.x > 0 {
				game.player.velocity.x = 0
			}
		}

		// Aim the shotgun at the mouse cursor.
		shotgun_anchor := rl.Vector2{
			game.player.position.x + f32(PLAYER_WIDTH) / 2,
			game.player.position.y + f32(PLAYER_HEIGHT) / 2,
		}
		mouse_position := rl.GetScreenToWorld2D(rl.GetMousePosition(), game_camera(game^))
		game.player.facing_left = mouse_position.x < shotgun_anchor.x
		game.shotgun.angle_degrees = math.to_degrees( // Convert the angle from radians to degrees
			math.atan2(mouse_position.y - shotgun_anchor.y, mouse_position.x - shotgun_anchor.x), 
		)

		// Choose a movement animation row and advance its frames.
		game.player.animation_time += delta_time
		if !game.player.grounded {
			if game.player.jump_start_timer > 0 {
				game.player.animation_row = 2
				game.player.animation_frame = 0
			} else if game.player.velocity.y < -80 {
				game.player.animation_row = 2
				game.player.animation_frame = 1
			} else if game.player.velocity.y < 80 {
				game.player.animation_row = 2
				game.player.animation_frame = 2
			} else {
				game.player.animation_row = 3
				game.player.animation_frame = int(game.player.animation_time * PLAYER_ANIMATION_FPS) % 2
			}
		} else if math.abs(game.player.velocity.x) > PLAYER_RUN_SPEED_THRESHOLD {
			game.player.animation_row = 1
			game.player.animation_frame = int(game.player.animation_time * PLAYER_ANIMATION_FPS) % 6
		} else if move_left || move_right {
			game.player.animation_row = 0
			game.player.animation_frame = int(game.player.animation_time * PLAYER_ANIMATION_FPS) % 6
		} else {
			game.player.animation_row = 0
			game.player.animation_frame = 0
		}

		// Fire six projectiles in a spread toward the cursor when clicked.
		if rl.IsMouseButtonPressed(.LEFT) {
			direction := rl.Vector2{mouse_position.x - shotgun_anchor.x, mouse_position.y - shotgun_anchor.y} // Calculate the direction vector from the shotgun to the mouse cursor
			direction_length := math.sqrt(direction.x * direction.x + direction.y * direction.y) // Calculate the length of the direction vector
			if direction_length > 0 { // Normalize the direction vector to get a unit vector
				trigger_screen_shake(game, 5)
				direction.x /= direction_length
				direction.y /= direction_length
				// Recoil launches the player opposite the shot's aim direction.
				game.player.velocity.x -= direction.x * SHOTGUN_RECOIL_SPEED
				game.player.velocity.y -= direction.y * SHOTGUN_RECOIL_SPEED
				aim_angle := math.atan2(direction.y, direction.x)
				spread := math.to_radians(SHOTGUN_SPREAD_DEGREES)

				for pellet_index in 0..<SHOTGUN_PELLET_COUNT { // Loop through each pellet and calculate its angle based on the spread
					spread_fraction := f32(pellet_index) / f32(SHOTGUN_PELLET_COUNT - 1) - 0.5
					pellet_angle := aim_angle + spread_fraction * spread
					pellet_direction := rl.Vector2{math.cos(pellet_angle), math.sin(pellet_angle)}
					append(&game.projectiles, Projectile{
						position = rl.Vector2{
							shotgun_anchor.x + pellet_direction.x * 42,
							shotgun_anchor.y + pellet_direction.y * 42,
						},
						velocity = rl.Vector2{
							pellet_direction.x * PROJECTILE_SPEED,
							pellet_direction.y * PROJECTILE_SPEED,
						},
						radius = PROJECTILE_RADIUS,
					})
				}
			}
		}

		// Update enemies
		for &enemy in game.enemies {
			update_enemy_speed(&enemy) // Adjust the enemy's speed based on its current health.
			enemy.position.x += enemy.speed * enemy.patrol_direction * delta_time
			if enemy.position.x < enemy.left_bound {
				enemy.position.x = enemy.left_bound
				enemy.patrol_direction = 1
			} else if enemy.position.x > enemy.right_bound {
				enemy.position.x = enemy.right_bound
				enemy.patrol_direction = -1
			}
		}

		// Damage the player on enemy contact, with a brief cooldown between hits.
		for enemy in game.enemies {
			touching_enemy :=
				game.player.position.x < enemy.position.x + 26 && 
				game.player.position.x + f32(PLAYER_WIDTH) > enemy.position.x && 
				game.player.position.y < enemy.position.y + 30 &&
				game.player.position.y + f32(PLAYER_HEIGHT) > enemy.position.y
			if touching_enemy && game.player.damage_cooldown == 0 {
				game.player.health -= 1
				if game.player.health < 0 {
					game.player.health = 0
				}
				game.player.damage_cooldown = 1
				trigger_screen_shake(game, 6)
				break
			}
		}

		// Move projectiles, stopping them at platforms or enemies.
		for projectile_index := len(game.projectiles) - 1; projectile_index >= 0; projectile_index -= 1 {
			projectile := &game.projectiles[projectile_index]
			movement := rl.Vector2{
				projectile.velocity.x * delta_time,
				projectile.velocity.y * delta_time,
			}
			movement_distance := math.sqrt(movement.x * movement.x + movement.y * movement.y)
			step_count := int(math.ceil(movement_distance / (projectile.radius * 2)))
			if step_count < 1 {
				step_count = 1
			}

			remove_projectile :=
				false
			hit_platform := false

			// Small movement steps prevent fast pellets tunneling through platforms.
			for step_index in 0..<step_count {
				projectile.position.x += movement.x / f32(step_count)
				projectile.position.y += movement.y / f32(step_count)

				for platform in game.platforms {
					platform_rect := rl.Rectangle{
						platform.position.x,
						platform.position.y,
						platform.size.x,
						platform.size.y,
					}
					if rl.CheckCollisionCircleRec(projectile.position, projectile.radius, platform_rect) {
						append(&game.impacts, Impact_Effect{position = projectile.position})
						trigger_screen_shake(game, 3)
						remove_projectile = true
						hit_platform = true
						break
					}
				}

				if hit_platform {
					break
				}

				if projectile.position.x < 0 ||
				   projectile.position.x > f32(WINDOW_WIDTH) ||
				   projectile.position.y < 0 ||
				   projectile.position.y > f32(WINDOW_HEIGHT) {
					remove_projectile = true
					break
				}
			}

			enemy_index := 0
			for enemy_index < len(game.enemies) && !remove_projectile {
				enemy := &game.enemies[enemy_index]
				hit_enemy :=
					projectile.position.x + projectile.radius >= enemy.position.x &&
					projectile.position.x - projectile.radius <= enemy.position.x + 26 &&
					projectile.position.y + projectile.radius >= enemy.position.y &&
					projectile.position.y - projectile.radius <= enemy.position.y + 30

				if hit_enemy {
					player_center := rl.Vector2{
						game.player.position.x + f32(PLAYER_WIDTH) / 2,
						game.player.position.y + f32(PLAYER_HEIGHT) / 2,
					}
					enemy_center := rl.Vector2{enemy.position.x + 13, enemy.position.y + 15}
					distance_x := player_center.x - enemy_center.x
					distance_y := player_center.y - enemy_center.y
					distance := math.sqrt(distance_x * distance_x + distance_y * distance_y)
					enemy.health -= shotgun_damage_at_distance(distance)
					update_enemy_speed(enemy)
					trigger_screen_shake(game, 2)
					remove_projectile = true
					if enemy.health <= 0 {
						ordered_remove(&game.enemies, enemy_index)
					}
				} else {
					enemy_index += 1
				}
			}

			if remove_projectile {
				ordered_remove(&game.projectiles, projectile_index)
			}
		}

		// Advance impact animations and remove finished effects.
		for impact_index := len(game.impacts) - 1; impact_index >= 0; impact_index -= 1 {
			game.impacts[impact_index].elapsed += delta_time
			if game.impacts[impact_index].elapsed >= IMPACT_LIFETIME {
				ordered_remove(&game.impacts, impact_index)
			}
		}

	case .PAUSED:
		if rl.IsKeyPressed(.R) {
			reset_level(game)
			game.state = .PLAYING
			return
		}
		if rl.IsKeyPressed(.M) || rl.IsKeyPressed(.ENTER) || rl.IsKeyPressed(.ESCAPE) {
			game.state = .PLAYING
			return
		}
	}
}
