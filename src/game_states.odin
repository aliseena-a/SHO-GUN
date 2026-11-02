package sho_gun

import math "core:math"
import rl "vendor:raylib"

PLAYER_WIDTH :: 30
PLAYER_HEIGHT :: 42	
PLAYER_SPRITE_FRAME_WIDTH :: 30
PLAYER_SPRITE_FRAME_HEIGHT :: 42
ARMED_FRAME_WIDTH :: 64
ARMED_FRAME_HEIGHT :: 69
ARMED_ORIGIN_X :: 21
ARMED_ORIGIN_Y :: 12
ARMED_IDLE_ROW :: 0
ARMED_WALK_ROW :: 1
ARMED_SWING_RIGHT_ROW :: 2
ARMED_SWING_LEFT_ROW :: 3
ARMED_SWING_UP_ROW :: 4
ARMED_SWING_DOWN_ROW :: 5
ARMED_GROUP_SLASH_ROW :: 6
ARMED_SWING_FRAME_COUNT :: 8
ARMED_GROUP_FRAME_COUNT :: 20
ARMED_IDLE_FRAME_COUNT :: 4
ARMED_WALK_FRAME_COUNT :: 6
PLAYER_ANIMATION_FPS :: 10.0
SWORD_SWING_FPS :: 24.0
SWORD_GROUP_FPS :: 30.0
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
SWORD_LIGHT_RANGE :: 72.0
SWORD_REGULAR_RANGE :: 88.0
SWORD_GROUP_RANGE :: 80.0
SWORD_SLASH_HALF_ANGLE_COS :: 0.35
SWORD_LIGHT_DAMAGE :: 1.0
SWORD_REGULAR_DAMAGE :: 2.0
SWORD_GROUP_DAMAGE :: 1.0
SLASH_EFFECT_FRAME_COUNT :: 6
SLASH_EFFECT_FPS :: 24.0
SLASH_EFFECT_DURATION :: f32(SLASH_EFFECT_FRAME_COUNT) / SLASH_EFFECT_FPS
GROUP_SLASH_EFFECT_DURATION :: f32(ARMED_GROUP_FRAME_COUNT) / SWORD_GROUP_FPS
SWORD_LIGHT_COOLDOWN :: 0.32
SWORD_REGULAR_COOLDOWN :: 0.42
SWORD_GROUP_COOLDOWN :: 0.62
SWORD_HOLD_THRESHOLD :: 0.20
RIGHT_SLASH_FRAME :: 6
LEFT_SLASH_FRAME :: 6
UP_SLASH_FRAME :: 6
DOWN_SLASH_FRAME :: 6
GROUP_SLASH_FRAME :: 2

sword_slash_duration :: proc(slash_type: Slash_Type) -> f32 {
	switch slash_type {
	case .LIGHT:
		return f32(ARMED_SWING_FRAME_COUNT) / SWORD_SWING_FPS
	case .REGULAR:
		return f32(ARMED_SWING_FRAME_COUNT) / SWORD_SWING_FPS
	case .GROUP:
		return f32(ARMED_GROUP_FRAME_COUNT) / SWORD_GROUP_FPS
	}
	return f32(ARMED_SWING_FRAME_COUNT) / SWORD_SWING_FPS
}

sword_slash_frame :: proc(slash_type: Slash_Type, direction: Swing_Direction) -> int {
	if slash_type == .GROUP {
		return GROUP_SLASH_FRAME
	}
	switch direction {
	case .RIGHT:
		return RIGHT_SLASH_FRAME
	case .LEFT:
		return LEFT_SLASH_FRAME
	case .UP:
		return UP_SLASH_FRAME
	case .DOWN:
		return DOWN_SLASH_FRAME
	}
	return RIGHT_SLASH_FRAME
}

sword_slash_direction :: proc(aim: rl.Vector2) -> Swing_Direction {
	if math.abs(aim.x) >= math.abs(aim.y) {
		if aim.x < 0 {
			return .LEFT
		}
		return .RIGHT
	}
	if aim.y < 0 {
		return .UP
	}
	return .DOWN
}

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
	game.weapon_mode = .SHOTGUN
	game.sword_attack_active = false
	game.sword_attack_elapsed = 0
	game.slash_effect_triggered = false
	game.slash_effect_active = false
	game.slash_effect_elapsed = 0
	game.sword_attack_cooldown = 0
	game.left_click_hold_time = 0
	game.left_click_pending = false
	game.group_slash_held = false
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

start_sword_slash :: proc(game: ^Game, slash_type: Slash_Type, aim_direction: rl.Vector2, aim_angle: f32) {
	cooldown: f32
	switch slash_type {
	case .LIGHT:
		cooldown = SWORD_LIGHT_COOLDOWN
	case .REGULAR:
		cooldown = SWORD_REGULAR_COOLDOWN
	case .GROUP:
		cooldown = SWORD_GROUP_COOLDOWN
	}

	game.slash_type = slash_type
	game.swing_direction = sword_slash_direction(aim_direction)
	game.sword_attack_active = true
	game.sword_attack_elapsed = 0
	game.sword_attack_aim_direction = aim_direction
	game.sword_attack_angle = aim_angle
	game.slash_effect_triggered = false
	game.sword_attack_cooldown = cooldown
	game.player.velocity.x = 0
	game.player.facing_left = aim_direction.x < 0
}

damage_enemies_with_sword :: proc(game: ^Game) {
	player_center := rl.Vector2{
		game.player.position.x + f32(PLAYER_WIDTH) / 2,
		game.player.position.y + f32(PLAYER_HEIGHT) / 2,
	}
	aim_direction := game.sword_attack_aim_direction
	damage: f32 = SWORD_LIGHT_DAMAGE
	range: f32 = SWORD_LIGHT_RANGE
	if game.slash_type == .REGULAR {
		damage = SWORD_REGULAR_DAMAGE
		range = SWORD_REGULAR_RANGE
	} else if game.slash_type == .GROUP {
		damage = SWORD_GROUP_DAMAGE
		range = SWORD_GROUP_RANGE
	}
	for enemy_index := len(game.enemies) - 1; enemy_index >= 0; enemy_index -= 1 {
		enemy := &game.enemies[enemy_index]
		enemy_center := rl.Vector2{enemy.position.x + 13, enemy.position.y + 15}
		to_enemy := rl.Vector2{
			enemy_center.x - player_center.x,
			enemy_center.y - player_center.y,
		}
		distance := math.sqrt(to_enemy.x * to_enemy.x + to_enemy.y * to_enemy.y)
		if distance <= range && distance > 0 {
			dot := (to_enemy.x * aim_direction.x + to_enemy.y * aim_direction.y) / distance
			if dot >= SWORD_SLASH_HALF_ANGLE_COS {
				enemy.health -= damage
				update_enemy_speed(enemy)
				trigger_screen_shake(game, 3)
				if enemy.health <= 0 {
					ordered_remove(&game.enemies, enemy_index)
				}
			}
		}
	}
}

update_sword_attack :: proc(game: ^Game, delta_time: f32) {
	if game.slash_effect_active {
		game.slash_effect_elapsed += delta_time
		effect_duration := SLASH_EFFECT_DURATION
		if game.slash_type == .GROUP {
			effect_duration = GROUP_SLASH_EFFECT_DURATION
		}
		if game.slash_effect_elapsed >= effect_duration {
			game.slash_effect_active = false
		} else {
			player_center := rl.Vector2{
				game.player.position.x + f32(PLAYER_WIDTH) / 2,
				game.player.position.y + f32(PLAYER_HEIGHT) / 2,
			}
			game.slash_effect_position = rl.Vector2{
				player_center.x + game.sword_attack_aim_direction.x * 36,
				player_center.y + game.sword_attack_aim_direction.y * 36,
			}
		}
	}

	if !game.sword_attack_active {
		return
	}
	game.sword_attack_elapsed += delta_time
	attack_frame := int(game.sword_attack_elapsed * SWORD_SWING_FPS)
	if game.slash_type == .GROUP {
		attack_frame = int(game.sword_attack_elapsed * SWORD_GROUP_FPS)
	}
	if !game.slash_effect_triggered &&
	   attack_frame >= sword_slash_frame(game.slash_type, game.swing_direction) {
		game.slash_effect_triggered = true
		game.slash_effect_active = true
		game.slash_effect_elapsed = 0
		game.slash_effect_angle = game.sword_attack_angle
		player_center := rl.Vector2{
			game.player.position.x + f32(PLAYER_WIDTH) / 2,
			game.player.position.y + f32(PLAYER_HEIGHT) / 2,
		}
		game.slash_effect_position = rl.Vector2{
			player_center.x + game.sword_attack_aim_direction.x * 36,
			player_center.y + game.sword_attack_aim_direction.y * 36,
		}
		damage_enemies_with_sword(game)
	}
	if game.sword_attack_elapsed >= sword_slash_duration(game.slash_type) {
		game.sword_attack_active = false
	}
}

handle_sword_input :: proc(game: ^Game, aim_direction: rl.Vector2, aim_angle: f32, delta_time: f32) {
	if game.weapon_mode != .SWORD {
		game.left_click_pending = false
		game.group_slash_held = false
		return
	}

	if rl.IsMouseButtonPressed(.RIGHT) &&
	   game.sword_attack_cooldown == 0 &&
	   !game.sword_attack_active {
		game.left_click_pending = false
		game.group_slash_held = false
		start_sword_slash(game, .REGULAR, aim_direction, aim_angle)
		return
	}

	if rl.IsMouseButtonPressed(.LEFT) &&
	   game.sword_attack_cooldown == 0 &&
	   !game.sword_attack_active {
		game.left_click_pending = true
		game.left_click_hold_time = 0
	}
	if game.left_click_pending && rl.IsMouseButtonDown(.LEFT) {
		game.left_click_hold_time += delta_time
		if game.left_click_hold_time >= SWORD_HOLD_THRESHOLD {
			game.left_click_pending = false
			game.group_slash_held = true
			if game.sword_attack_cooldown == 0 && !game.sword_attack_active {
				start_sword_slash(game, .GROUP, aim_direction, aim_angle)
			}
		}
	}
	if game.left_click_pending && rl.IsMouseButtonReleased(.LEFT) {
		game.left_click_pending = false
		if game.sword_attack_cooldown == 0 && !game.sword_attack_active {
			start_sword_slash(game, .LIGHT, aim_direction, aim_angle)
		}
	}
	if !rl.IsMouseButtonDown(.LEFT) {
		game.group_slash_held = false
	} else if game.group_slash_held &&
	          game.sword_attack_cooldown == 0 &&
	          !game.sword_attack_active {
		start_sword_slash(game, .GROUP, aim_direction, aim_angle)
	}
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
		if rl.IsKeyPressed(.Q) && !game.sword_attack_active {
			game.weapon_mode = .SHOTGUN if game.weapon_mode == .SWORD else .SWORD
			game.left_click_pending = false
			game.group_slash_held = false
			game.left_click_hold_time = 0
		}
		game.sword_attack_cooldown = max(0, game.sword_attack_cooldown - delta_time)
		update_sword_attack(game, delta_time)
		slash_anchor := rl.Vector2{
			game.player.position.x + f32(PLAYER_WIDTH) / 2,
			game.player.position.y + f32(PLAYER_HEIGHT) / 2,
		}
		slash_mouse_position := rl.GetScreenToWorld2D(rl.GetMousePosition(), game_camera(game^))
		if !game.sword_attack_active {
			game.player.facing_left = slash_mouse_position.x < slash_anchor.x
		}
		slash_aim_angle := math.to_degrees(
			math.atan2(slash_mouse_position.y - slash_anchor.y, slash_mouse_position.x - slash_anchor.x),
		)
		slash_aim_radians := math.to_radians(slash_aim_angle)
		slash_aim_direction := rl.Vector2{math.cos(slash_aim_radians), math.sin(slash_aim_radians)}
		handle_sword_input(game, slash_aim_direction, slash_aim_angle, delta_time)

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

		// Apply and gradually damp horizontal recoil while sword attacks animate.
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
		if !game.sword_attack_active {
			game.player.facing_left = mouse_position.x < shotgun_anchor.x
		}
		game.shotgun.angle_degrees = math.to_degrees( // Convert the angle from radians to degrees
			math.atan2(mouse_position.y - shotgun_anchor.y, mouse_position.x - shotgun_anchor.x), 
		)
		aim_radians := math.to_radians(game.shotgun.angle_degrees)
		aim_direction := rl.Vector2{math.cos(aim_radians), math.sin(aim_radians)}

		// Select an animation from the armed sheet or the existing unarmed sheet.
		game.player.animation_time += delta_time
		if game.weapon_mode == .SWORD {
			if game.sword_attack_active {
				if game.slash_type == .GROUP {
					game.player.animation_row = ARMED_GROUP_SLASH_ROW
					game.player.animation_frame = min(
						int(game.sword_attack_elapsed * SWORD_GROUP_FPS),
						ARMED_GROUP_FRAME_COUNT - 1,
					)
				} else {
					switch game.swing_direction {
					case .RIGHT:
						game.player.animation_row = ARMED_SWING_RIGHT_ROW
					case .LEFT:
						game.player.animation_row = ARMED_SWING_LEFT_ROW
					case .UP:
						game.player.animation_row = ARMED_SWING_UP_ROW
					case .DOWN:
						game.player.animation_row = ARMED_SWING_DOWN_ROW
					}
					game.player.animation_frame = min(
						int(game.sword_attack_elapsed * SWORD_SWING_FPS),
						ARMED_SWING_FRAME_COUNT - 1,
					)
				}
			} else if move_left || move_right || math.abs(game.player.velocity.x) > PLAYER_RUN_SPEED_THRESHOLD {
				game.player.animation_row = ARMED_WALK_ROW
				game.player.animation_frame =
					int(game.player.animation_time * PLAYER_ANIMATION_FPS) % ARMED_WALK_FRAME_COUNT
			} else {
				game.player.animation_row = ARMED_IDLE_ROW
				game.player.animation_frame =
					int(game.player.animation_time * PLAYER_ANIMATION_FPS) % ARMED_IDLE_FRAME_COUNT
			}
		} else if !game.player.grounded {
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
		if game.weapon_mode == .SHOTGUN && rl.IsMouseButtonPressed(.LEFT) {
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
