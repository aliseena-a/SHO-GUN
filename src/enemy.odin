package sho_gun

import math "core:math"
import rl "vendor:raylib"

// REGULAR ENEMY CONSTANTS (Enemy1)
ENEMY_HIT_FLASH_DURATION :: 0.12
ENEMY_KNOCKBACK_SPEED :: 85.0 
ENEMY_KNOCKBACK_DAMPING :: 8.0
ENEMY_WIDTH :: 26.0
ENEMY_HEIGHT :: 30.0
ENEMY_HURT_DURATION :: 0.12
ENEMY_ATTACK_HIT_FRAME :: 10
ENEMY_IDLE_FRAME_WIDTH :: 64
ENEMY_RUN_FRAME_WIDTH :: 96
ENEMY_ATTACK_FRAME_WIDTH :: 144
ENEMY_DEATH_FRAME_WIDTH :: 96
ENEMY_FRAME_HEIGHT :: 64
ENEMY_FRAME_FOOT_Y :: 44
ENEMY_IDLE_FRAME_COUNT :: 15
ENEMY_RUN_FRAME_COUNT :: 8
ENEMY_ATTACK_FRAME_COUNT :: 22
ENEMY_DEATH_FRAME_COUNT :: 15
ENEMY_IDLE_FPS :: 8.0
ENEMY_RUN_FPS :: 12.0
ENEMY_ATTACK_FPS :: 24.0
ENEMY_DEATH_FPS :: 18.0
ENEMY_RENDER_SCALE :: 1.50

// SORCERER CONSTANTS (Enemy2)
SORCERER_WIDTH :: 32.0
SORCERER_HEIGHT :: 40.0
SORCERER_FRAME_WIDTH :: 200
SORCERER_FRAME_HEIGHT :: 200
SORCERER_FRAME_COUNT :: 10
SORCERER_ANIMATION_FPS :: 10.0
SORCERER_RENDER_SCALE :: 0.5
SORCERER_CAST_FRAME :: 6
SORCERER_HURT_DURATION :: 0.2
SORCERER_DEATH_DURATION :: 0.6
SORCERER_ORB_FRAME_COUNT :: 5
SORCERER_ORB_ANIMATION_FPS :: 12.0

// GOLLUX CONSTANTS (Enemy3)
GOLLUX_WIDTH :: 85.0
GOLLUX_HEIGHT :: 85.0
GOLLUX_RENDER_SIZE :: 160.0
GOLLUX_IDLE_FRAME_COUNT :: 5
GOLLUX_MOVE_FRAME_COUNT :: 8
GOLLUX_ATTACK_FRAME_COUNT :: 19
GOLLUX_HIT_FRAME_COUNT :: 4
GOLLUX_IDLE_FRAME_WIDTH :: 128
GOLLUX_PADDED_FRAME_WIDTH :: 384
GOLLUX_PADDED_FRAME_OFFSET :: 128
GOLLUX_IDLE_FPS :: 6.0
GOLLUX_MOVE_FPS :: 8.0
GOLLUX_ATTACK_FPS :: 8.0
GOLLUX_ATTACK_HIT_FRAME :: 4
GOLLUX_ATTACK_DAMAGE :: 1
GOLLUX_HIT_FPS :: 12.0
GOLLUX_HURT_DURATION :: 0.3
GOLLUX_DEATH_DURATION :: 0.8
GOLLUX_CHASE_HYSTERESIS :: 8.0

gollux_animation_source :: proc(state: Enemy_State, frame: int) -> rl.Rectangle {
	frame_count := GOLLUX_IDLE_FRAME_COUNT
	cell_width := GOLLUX_IDLE_FRAME_WIDTH
	source_offset := 0
	switch state {
	case .IDLE:
	case .PATROL, .CHASE:
		frame_count = GOLLUX_MOVE_FRAME_COUNT
		cell_width = GOLLUX_PADDED_FRAME_WIDTH
		source_offset = GOLLUX_PADDED_FRAME_OFFSET
	case .ATTACK:
		frame_count = GOLLUX_ATTACK_FRAME_COUNT
		cell_width = GOLLUX_PADDED_FRAME_WIDTH
		source_offset = GOLLUX_PADDED_FRAME_OFFSET
	case .HURT, .DEAD:
		frame_count = GOLLUX_HIT_FRAME_COUNT
		cell_width = GOLLUX_PADDED_FRAME_WIDTH
		source_offset = GOLLUX_PADDED_FRAME_OFFSET
	}
	selected_frame := clamp(frame, 0, frame_count - 1)
	return rl.Rectangle{
		f32(selected_frame * cell_width + source_offset),
		0,
		f32(GOLLUX_IDLE_FRAME_WIDTH),
		f32(GOLLUX_IDLE_FRAME_WIDTH),
	}
}

gollux_player_in_melee_range :: proc(
	enemy: Enemy,
	player: Player,
	attack_range: f32,
	facing_direction: f32,
) -> bool {
	to_player_x :=
		player.position.x + f32(PLAYER_WIDTH) / 2 -
		(enemy.position.x + GOLLUX_WIDTH / 2)
	if math.abs(to_player_x) > attack_range + GOLLUX_WIDTH / 2 {
		return false
	}
	if facing_direction > 0 && to_player_x < 0 ||
	   facing_direction < 0 && to_player_x > 0 {
		return false
	}
	return enemy.position.y + GOLLUX_HEIGHT > player.position.y &&
		enemy.position.y < player.position.y + f32(PLAYER_HEIGHT)
}

// Adjust movement speed to match the enemy's remaining health.
update_enemy_speed :: proc(enemy: ^Enemy) {
	enemy.speed = enemy.base_speed * enemy.health / enemy.max_health
}

// Return the collision-box size for an enemy.
enemy_size :: proc(enemy: Enemy) -> rl.Vector2 {
	if enemy.is_gollux {
		return rl.Vector2{GOLLUX_WIDTH, GOLLUX_HEIGHT}
	}
	if enemy.is_sorcerer {
		return rl.Vector2{SORCERER_WIDTH, SORCERER_HEIGHT}
	}
	return rl.Vector2{ENEMY_WIDTH, ENEMY_HEIGHT}
}

// Calculate how long an enemy's current animation should play.
enemy_animation_duration :: proc(state: Enemy_State) -> f32 {
	switch state {
	case .IDLE:
		return f32(ENEMY_IDLE_FRAME_COUNT) / ENEMY_IDLE_FPS
	case .PATROL, .CHASE:
		return f32(ENEMY_RUN_FRAME_COUNT) / ENEMY_RUN_FPS
	case .ATTACK:
		return f32(ENEMY_ATTACK_FRAME_COUNT) / ENEMY_ATTACK_FPS
	case .HURT:
		return ENEMY_HURT_DURATION
	case .DEAD:
		return f32(ENEMY_DEATH_FRAME_COUNT) / ENEMY_DEATH_FPS
	}
	return 0
}

// Apply hit flash, damage, and the enemy's reaction to being hit.
damage_enemy :: proc(enemy: ^Enemy, damage: f32, hit_direction_x: f32) {
	enemy.hit_flash_timer = ENEMY_HIT_FLASH_DURATION
	if !enemy.is_sorcerer && !enemy.is_gollux && math.abs(hit_direction_x) > 0.1 {
		enemy.knockback_velocity.x = (1 if hit_direction_x > 0 else -1) * ENEMY_KNOCKBACK_SPEED
	}
	if enemy.state == .DEAD {
		return
	}
	enemy.health -= damage
	if enemy.health <= 0 {
		enemy.health = 0
		enemy.state = .DEAD
		enemy.state_timer = 0
		enemy.animation_time = 0
		return
	}
	if enemy.is_gollux {
		return
	}
	if enemy.state != .HURT {
		enemy.previous_state = enemy.state
	}
	enemy.state = .HURT
	enemy.state_timer = 0
	enemy.animation_time = 0
	update_enemy_speed(enemy)
}

// Release an orb from the sorcerer and save the initial aim direction.
spawn_sorcerer_orb :: proc(game: ^Game, enemy: Enemy) {
	player_center := rl.Vector2{
		game.player.position.x + f32(PLAYER_WIDTH) / 2,
		game.player.position.y + f32(PLAYER_HEIGHT) / 2,
	}
	orb_position := rl.Vector2{
		enemy.position.x + SORCERER_WIDTH / 2,
		enemy.position.y + SORCERER_HEIGHT / 2,
	}
	direction := rl.Vector2{player_center.x - orb_position.x, player_center.y - orb_position.y}
	length := math.sqrt(direction.x * direction.x + direction.y * direction.y)
	if length > 0 {
		direction.x /= length
		direction.y /= length
	} else {
		direction.x = 1 if enemy.patrol_direction >= 0 else -1
	}
	append(&game.sorcerer_orbs, Sorcerer_Orb{
		position = orb_position,
		velocity = rl.Vector2{
			direction.x * game.balance.sorcerer_orb_speed,
			direction.y * game.balance.sorcerer_orb_speed,
		},
		speed = game.balance.sorcerer_orb_speed,
		radius = game.balance.sorcerer_orb_radius,
		homing_time = game.balance.sorcerer_orb_homing_duration,
		lifetime = game.balance.sorcerer_orb_lifetime,
	})
}

// Keep a retreating sorcerer over the platform or wall beneath it.
sorcerer_limit_to_support :: proc(game: Game, enemy: Enemy, next_x: f32) -> f32 {
	enemy_bottom := enemy.position.y + SORCERER_HEIGHT
	for platform in game.platforms {
		platform_right := platform.position.x + platform.size.x
		overlaps_current_x :=
			enemy.position.x + SORCERER_WIDTH > platform.position.x &&
			enemy.position.x < platform_right
		if !overlaps_current_x || math.abs(enemy_bottom-platform.position.y) > 1.5 {
			continue
		}
		if platform.size.x >= SORCERER_WIDTH {
			return clamp(next_x, platform.position.x, platform_right-SORCERER_WIDTH)
		}
		half_width := f32(SORCERER_WIDTH) / 2
		return clamp(next_x, platform.position.x-half_width, platform_right-half_width)
	}
	for wall in game.walls {
		wall_right := wall.position.x + wall.size.x
		overlaps_current_x :=
			enemy.position.x + SORCERER_WIDTH > wall.position.x &&
			enemy.position.x < wall_right
		if !overlaps_current_x || math.abs(enemy_bottom-wall.position.y) > 1.5 {
			continue
		}
		if wall.size.x >= SORCERER_WIDTH {
			return clamp(next_x, wall.position.x, wall_right-SORCERER_WIDTH)
		}
		half_width := f32(SORCERER_WIDTH) / 2
		return clamp(next_x, wall.position.x-half_width, wall_right-half_width)
	}
	return next_x
}

// Apply gravity and land the sorcerer on walls or platforms.
update_sorcerer_physics :: proc(game: Game, enemy: ^Enemy, delta_time: f32) {
	previous_y := enemy.position.y
	enemy.velocity_y += GRAVITY * delta_time
	enemy.position.y += enemy.velocity_y * delta_time
	enemy.grounded = false

	for wall in game.walls {
		enemy_right := enemy.position.x + f32(SORCERER_WIDTH)
		enemy_bottom := enemy.position.y + f32(SORCERER_HEIGHT)
		previous_bottom := previous_y + f32(SORCERER_HEIGHT)
		overlaps_wall_x :=
			enemy_right > wall.position.x &&
			enemy.position.x < wall.position.x + wall.size.x
		if overlaps_wall_x && enemy.velocity_y > 0 &&
		   previous_bottom <= wall.position.y && enemy_bottom >= wall.position.y {
			enemy.position.y = wall.position.y - f32(SORCERER_HEIGHT)
			enemy.velocity_y = 0
			enemy.grounded = true
		} else if overlaps_wall_x && enemy.velocity_y < 0 &&
		          previous_y >= wall.position.y + wall.size.y &&
		          enemy.position.y <= wall.position.y + wall.size.y {
			enemy.position.y = wall.position.y + wall.size.y
			enemy.velocity_y = 0
		}
	}

	for platform in game.platforms {
		enemy_bottom := enemy.position.y + f32(SORCERER_HEIGHT)
		previous_bottom := previous_y + f32(SORCERER_HEIGHT)
		overlaps_platform :=
			enemy.position.x + f32(SORCERER_WIDTH) > platform.position.x &&
			enemy.position.x < platform.position.x + platform.size.x
		if overlaps_platform && enemy.velocity_y >= 0 &&
		   previous_bottom <= platform.position.y && enemy_bottom >= platform.position.y {
			enemy.position.y = platform.position.y - f32(SORCERER_HEIGHT)
			enemy.velocity_y = 0
			enemy.grounded = true
		}
	}
}

// Update the sorcerer's retreat and cast.
update_sorcerer_enemy :: proc(game: ^Game, enemy: ^Enemy, delta_time: f32) -> bool {
	update_sorcerer_physics(game^, enemy, delta_time)

	if enemy.state == .DEAD {
		enemy.state_timer += delta_time
		enemy.animation_frame = SORCERER_FRAME_COUNT - 1
		return enemy.state_timer >= SORCERER_DEATH_DURATION
	}
	if enemy.state == .HURT {
		enemy.state_timer += delta_time
		enemy.animation_frame = 0
		if enemy.state_timer >= SORCERER_HURT_DURATION {
			enemy.state = .IDLE
			enemy.state_timer = 0
		}
		return false
	}

	player_center := rl.Vector2{
		game.player.position.x + f32(PLAYER_WIDTH) / 2,
		game.player.position.y + f32(PLAYER_HEIGHT) / 2,
	}
	enemy_center := rl.Vector2{
		enemy.position.x + SORCERER_WIDTH / 2,
		enemy.position.y + SORCERER_HEIGHT / 2,
	}
	to_player := rl.Vector2{player_center.x - enemy_center.x, player_center.y - enemy_center.y}
	enemy.patrol_direction = 1 if to_player.x >= 0 else -1
	in_range :=
		math.abs(to_player.x) <= game.balance.sorcerer_detection_range &&
		math.abs(to_player.y) <= game.balance.sorcerer_detection_vertical_range

	// Stop retreating when a cast starts or is already playing.
	attack_will_start :=
		enemy.state != .ATTACK && in_range && enemy.attack_cooldown <= 0
	if enemy.state != .ATTACK && !attack_will_start && in_range &&
	   to_player.x != 0 && game.balance.sorcerer_retreat_speed > 0 {
		retreat_delta := game.balance.sorcerer_retreat_speed * delta_time
		if to_player.x > 0 {
			retreat_delta = -retreat_delta
		}
		max_x := max(0, game.level_size.x - SORCERER_WIDTH)
		next_x := clamp(enemy.position.x + retreat_delta, 0, max_x)
		for wall in game.walls {
			overlaps_y :=
				enemy.position.y + SORCERER_HEIGHT > wall.position.y &&
				enemy.position.y < wall.position.y + wall.size.y
			overlaps_x :=
				next_x + SORCERER_WIDTH > wall.position.x &&
				next_x < wall.position.x + wall.size.x
			if overlaps_x && overlaps_y {
				if retreat_delta > 0 {
					next_x = wall.position.x - SORCERER_WIDTH
				} else {
					next_x = wall.position.x + wall.size.x
				}
				next_x = clamp(next_x, 0, max_x)
			}
		}
		// Stop at the platform or wall edge instead of stepping off.
		next_x = sorcerer_limit_to_support(game^, enemy^, next_x)
		enemy.position.x = next_x
	}

	if enemy.state == .ATTACK {
		enemy.state_timer += delta_time
		enemy.animation_frame = min(
			int(enemy.state_timer * SORCERER_ANIMATION_FPS),
			SORCERER_FRAME_COUNT - 1,
		)
		if !enemy.attack_hit_applied && enemy.animation_frame >= SORCERER_CAST_FRAME {
			spawn_sorcerer_orb(game, enemy^)
			enemy.attack_hit_applied = true
		}
		if enemy.state_timer >= f32(SORCERER_FRAME_COUNT) / SORCERER_ANIMATION_FPS {
			enemy.state = .IDLE
			enemy.state_timer = 0
			enemy.attack_cooldown = game.balance.sorcerer_attack_cooldown
			enemy.animation_frame = 0
		}
	} else {
		enemy.animation_frame = 0
		if in_range && enemy.attack_cooldown <= 0 {
			enemy.state = .ATTACK
			enemy.state_timer = 0
			enemy.attack_hit_applied = false
		}
	}
	return false
}

// Give Gollux slow pursuit and a long, visual-only attack while keeping its body solid.
update_gollux_enemy :: proc(game: ^Game, enemy: ^Enemy, delta_time: f32) -> bool {
	if enemy.state == .DEAD {
		enemy.state_timer += delta_time
		enemy.animation_frame = GOLLUX_HIT_FRAME_COUNT - 1
		return enemy.state_timer >= GOLLUX_DEATH_DURATION
	}
	if enemy.state == .HURT {
		enemy.state_timer += delta_time
		enemy.animation_frame = min(
			int(enemy.state_timer * GOLLUX_HIT_FPS),
			GOLLUX_HIT_FRAME_COUNT - 1,
		)
		if enemy.state_timer >= GOLLUX_HURT_DURATION {
			enemy.state = enemy.previous_state
			if enemy.state == .ATTACK || enemy.state == .HURT || enemy.state == .DEAD {
				enemy.state = .IDLE
			}
			enemy.state_timer = 0
		}
	} else if enemy.state == .ATTACK {
		enemy.state_timer += delta_time
		enemy.animation_frame = min(
			int(enemy.state_timer * GOLLUX_ATTACK_FPS),
			GOLLUX_ATTACK_FRAME_COUNT - 1,
		)
		if !enemy.attack_hit_applied && enemy.animation_frame >= GOLLUX_ATTACK_HIT_FRAME {
			if gollux_player_in_melee_range(
				enemy^,
				game.player,
				game.balance.gollux_attack_range,
				enemy.patrol_direction,
			) && game.player.damage_cooldown <= 0 {
				gollux_dimensions := enemy_size(enemy^)
				damage_player(
					game,
					GOLLUX_ATTACK_DAMAGE,
					rl.Vector2{
						enemy.position.x + gollux_dimensions.x / 2,
						enemy.position.y + gollux_dimensions.y / 2,
					},
				)
				game.player.damage_cooldown = 0.6
				trigger_screen_shake(game, 4)
			}
			enemy.attack_hit_applied = true
		}
		if enemy.state_timer >= f32(GOLLUX_ATTACK_FRAME_COUNT) / GOLLUX_ATTACK_FPS {
			enemy.state = .IDLE
			enemy.state_timer = 0
			enemy.animation_time = 0
			enemy.attack_cooldown = game.balance.gollux_attack_cooldown
			enemy.animation_frame = 0
		}
	}

	player_center := rl.Vector2{
		game.player.position.x + f32(PLAYER_WIDTH) / 2,
		game.player.position.y + f32(PLAYER_HEIGHT) / 2,
	}
	gollux_center := rl.Vector2{
		enemy.position.x + GOLLUX_WIDTH / 2,
		enemy.position.y + GOLLUX_HEIGHT / 2,
	}
	to_player := rl.Vector2{player_center.x - gollux_center.x, player_center.y - gollux_center.y}
	detection_range := game.balance.gollux_detection_range
	if enemy.state == .CHASE {
		detection_range += GOLLUX_CHASE_HYSTERESIS
	}
	in_range :=
		math.abs(to_player.x) <= detection_range &&
		math.abs(to_player.y) <= detection_range
	is_attacking := enemy.state == .ATTACK || enemy.state == .HURT

	if !is_attacking &&
	   gollux_player_in_melee_range(enemy^, game.player, game.balance.gollux_attack_range, 0) &&
	   enemy.attack_cooldown <= 0 {
		enemy.state = .ATTACK
		enemy.state_timer = 0
		enemy.animation_frame = 0
		enemy.attack_hit_applied = false
		enemy.patrol_direction = 1 if to_player.x >= 0 else -1
		is_attacking = true
	}

	if !is_attacking {
		move_delta := f32(0)
		chase_distance := game.balance.gollux_attack_range + GOLLUX_CHASE_HYSTERESIS
		if enemy.state == .CHASE {
			chase_distance -= GOLLUX_CHASE_HYSTERESIS * 2
		}
		if in_range && math.abs(to_player.x) > chase_distance {
			move_delta = clamp(
				to_player.x,
				-game.balance.gollux_speed * delta_time,
				game.balance.gollux_speed * delta_time,
			)
			enemy.state = .CHASE
			if move_delta > 0 {
				enemy.patrol_direction = 1
			} else if move_delta < 0 {
				enemy.patrol_direction = -1
			}
		} else {
			enemy.state = .IDLE
		}

		next_x := clamp(enemy.position.x + move_delta, 0, max(0, game.level_size.x-GOLLUX_WIDTH))
		player_vertical_overlap :=
			enemy.position.y + GOLLUX_HEIGHT > game.player.position.y &&
			enemy.position.y < game.player.position.y + f32(PLAYER_HEIGHT)
		if player_vertical_overlap &&
		   next_x + GOLLUX_WIDTH > game.player.position.x &&
		   next_x < game.player.position.x + f32(PLAYER_WIDTH) {
			if move_delta > 0 {
				next_x = game.player.position.x - GOLLUX_WIDTH
			} else if move_delta < 0 {
				next_x = game.player.position.x + f32(PLAYER_WIDTH)
			}
		}

		for wall in game.walls {
			overlaps_y :=
				enemy.position.y + GOLLUX_HEIGHT > wall.position.y &&
				enemy.position.y < wall.position.y + wall.size.y
			overlaps_x :=
				next_x + GOLLUX_WIDTH > wall.position.x &&
				next_x < wall.position.x + wall.size.x
			if overlaps_x && overlaps_y {
				if move_delta > 0 {
					next_x = wall.position.x - GOLLUX_WIDTH
				} else if move_delta < 0 {
					next_x = wall.position.x + wall.size.x
				}
			}
		}
		enemy.position.x = clamp(next_x, 0, max(0, game.level_size.x-GOLLUX_WIDTH))
	}

	previous_y := enemy.position.y
	enemy.velocity_y += GRAVITY * delta_time
	enemy.position.y += enemy.velocity_y * delta_time
	enemy.grounded = false
	for wall in game.walls {
		overlaps_x :=
			enemy.position.x + GOLLUX_WIDTH > wall.position.x &&
			enemy.position.x < wall.position.x + wall.size.x
		enemy_bottom := enemy.position.y + GOLLUX_HEIGHT
		previous_bottom := previous_y + GOLLUX_HEIGHT
		if overlaps_x && enemy.velocity_y > 0 &&
		   previous_bottom <= wall.position.y && enemy_bottom >= wall.position.y {
			enemy.position.y = wall.position.y - GOLLUX_HEIGHT
			enemy.velocity_y = 0
			enemy.grounded = true
		} else if overlaps_x && enemy.velocity_y < 0 &&
		          previous_y >= wall.position.y + wall.size.y &&
		          enemy.position.y <= wall.position.y + wall.size.y {
			enemy.position.y = wall.position.y + wall.size.y
			enemy.velocity_y = 0
		}
	}
	for platform in game.platforms {
		overlaps_x :=
			enemy.position.x + GOLLUX_WIDTH > platform.position.x &&
			enemy.position.x < platform.position.x + platform.size.x
		enemy_bottom := enemy.position.y + GOLLUX_HEIGHT
		previous_bottom := previous_y + GOLLUX_HEIGHT
		if overlaps_x && enemy.velocity_y >= 0 &&
		   previous_bottom <= platform.position.y && enemy_bottom >= platform.position.y {
			enemy.position.y = platform.position.y - GOLLUX_HEIGHT
			enemy.velocity_y = 0
			enemy.grounded = true
		}
	}

	if enemy.state == .IDLE {
		enemy.animation_time += delta_time
		enemy.animation_frame = int(enemy.animation_time * GOLLUX_IDLE_FPS) % GOLLUX_IDLE_FRAME_COUNT
	} else if enemy.state == .CHASE {
		enemy.animation_time += delta_time
		enemy.animation_frame = int(enemy.animation_time * GOLLUX_MOVE_FPS) % GOLLUX_MOVE_FRAME_COUNT
	}
	return false
}

// Run enemy AI, physics, platform collision, and animation updates.
// Main flow: patrol -> chase -> attack; hurt interrupts, and dead enemies are removed.
update_enemies :: proc(game: ^Game, delta_time: f32) {
	player_center := rl.Vector2{
		game.player.position.x + f32(PLAYER_WIDTH) / 2,
		game.player.position.y + f32(PLAYER_HEIGHT) / 2,
	}

	// Iterate backwards to allow safe removal of dead enemies during the loop.
	for enemy_index := len(game.enemies) - 1; enemy_index >= 0; enemy_index -= 1 {
		enemy := &game.enemies[enemy_index]
		enemy.hit_flash_timer = max(0, enemy.hit_flash_timer - delta_time)
		enemy.attack_cooldown = max(0, enemy.attack_cooldown - delta_time)
		enemy.jump_cooldown = max(0, enemy.jump_cooldown - delta_time)

		if enemy.is_gollux {
			if update_gollux_enemy(game, enemy, delta_time) {
				ordered_remove(&game.enemies, enemy_index)
			}
			continue
		}
		if enemy.is_sorcerer {
			if update_sorcerer_enemy(game, enemy, delta_time) {
				ordered_remove(&game.enemies, enemy_index)
			}
			continue
		}

		// Detection requires both horizontal and vertical distance to be in range.
		enemy_center := rl.Vector2{enemy.position.x + ENEMY_WIDTH / 2, enemy.position.y + ENEMY_HEIGHT / 2}
		to_player := rl.Vector2{player_center.x - enemy_center.x, player_center.y - enemy_center.y}
		distance := math.sqrt(to_player.x * to_player.x + to_player.y * to_player.y)
		player_detected :=
			math.abs(to_player.x) <= game.balance.knight_aggro_range &&
			math.abs(to_player.y) <= game.balance.knight_aggro_vertical_range
		movement_x := f32(0)

		// In chase, delay jumps toward a player above or drop through a platform
		// when the player is below.
		if enemy.state == .CHASE && player_detected && enemy.grounded {
			if to_player.y < -game.balance.knight_drop_threshold && enemy.jump_cooldown == 0 { // Jump toward the player if they are above and the enemy is ready to jump.
				// A negative timer means the reaction delay has not started yet.
				if enemy.jump_reaction_timer < 0 {
					enemy.jump_reaction_timer = game.balance.knight_jump_reaction_delay
				} else {
					enemy.jump_reaction_timer = max(0, enemy.jump_reaction_timer - delta_time)
				}
				if enemy.jump_reaction_timer == 0 {
					enemy.velocity_y = -game.balance.knight_jump_speed
					enemy.grounded = false
					enemy.jump_cooldown = game.balance.knight_jump_cooldown
					enemy.jump_reaction_timer = -1
				}
			} else if to_player.y > game.balance.knight_drop_threshold { // Drop through a platform if the player is below and the enemy is above.
				enemy.jump_reaction_timer = -1
				for platform in game.platforms {
					enemy_bottom := enemy.position.y + ENEMY_HEIGHT
					overlaps_platform :=
						enemy.position.x + ENEMY_WIDTH > platform.position.x &&
						enemy.position.x < platform.position.x + platform.size.x
					if overlaps_platform && math.abs(enemy_bottom - platform.position.y) <= 1.5 {
						// Ignore this platform until the enemy has passed below it.
						enemy.drop_through_platform_y = platform.position.y
						enemy.grounded = false
						break
					}
				}
			} else {
				enemy.jump_reaction_timer = -1
			}
		} else if enemy.grounded {
			enemy.jump_reaction_timer = -1
		}

		// Choose behavior for the enemy's current state and update its transitions.
		switch enemy.state {
		case .IDLE:
			enemy.state_timer += delta_time
			enemy.animation_time += delta_time
			enemy.animation_frame = int(enemy.animation_time * ENEMY_IDLE_FPS) % ENEMY_IDLE_FRAME_COUNT
			if player_detected {
				enemy.state = .CHASE
				enemy.state_timer = 0
			} else if enemy.state_timer >= game.balance.knight_spawn_idle_duration {
				enemy.state = .PATROL
				enemy.state_timer = 0
			}
		case .PATROL:
			if player_detected {
				enemy.state = .CHASE
			} else if enemy.position.x < enemy.left_bound {  // Patrol back and forth between the left and right bounds.
				enemy.patrol_direction = 1
				movement_x = enemy.speed
			} else if enemy.position.x > enemy.right_bound { 
				enemy.patrol_direction = -1
				movement_x = -enemy.speed
			} else {
				movement_x = enemy.speed * enemy.patrol_direction
			}
		case .CHASE: // Chase the player while they are within leash range, otherwise return to patrol.
			player_outside_leash :=
				math.abs(to_player.x) > game.balance.knight_leash_range ||
				math.abs(to_player.y) > game.balance.knight_leash_vertical_range
			if player_outside_leash {
				enemy.state = .PATROL
				if enemy.position.x < enemy.left_bound {
					enemy.patrol_direction = 1
				} else if enemy.position.x > enemy.right_bound {
					enemy.patrol_direction = -1
				}
				movement_x = enemy.speed * enemy.patrol_direction
			} else if distance <= game.balance.knight_attack_range && enemy.attack_cooldown == 0 {
				// Start a new attack only when close enough and its cooldown has ended.
				enemy.state = .ATTACK
				enemy.patrol_direction = 1
				if to_player.x < 0 {
					enemy.patrol_direction = -1
				}
				enemy.state_timer = 0
				enemy.animation_time = 0
				enemy.animation_frame = 0
				enemy.attack_hit_applied = false
			} else if math.abs(to_player.x) > game.balance.knight_attack_range * 0.6 {
				enemy.patrol_direction = 1
				if to_player.x < 0 {
					enemy.patrol_direction = -1
				}
				movement_x = enemy.speed * enemy.patrol_direction
			}
		case .ATTACK: // Attack the player, applying damage only once per animation cycle.
			enemy.state_timer += delta_time
			enemy.animation_time = enemy.state_timer
			enemy.animation_frame = min(
				int(enemy.animation_time * ENEMY_ATTACK_FPS),
				ENEMY_ATTACK_FRAME_COUNT - 1,
			)
			if !enemy.attack_hit_applied && enemy.animation_frame >= ENEMY_ATTACK_HIT_FRAME {
				// This flag prevents the same attack animation from hitting repeatedly.
				if distance <= game.balance.knight_attack_range + 12 && game.player.damage_cooldown == 0 {
					damage_player(
						game,
						game.balance.knight_attack_damage,
						rl.Vector2{
							enemy.position.x + f32(ENEMY_WIDTH) / 2,
							enemy.position.y + f32(ENEMY_HEIGHT) / 2,
						},
					)
					game.player.damage_cooldown = 0.6
					trigger_screen_shake(game, 4)
				}
				enemy.attack_hit_applied = true
			}
			if enemy.state_timer >= enemy_animation_duration(.ATTACK) {
				enemy.state = .CHASE
				enemy.attack_cooldown = game.balance.knight_attack_cooldown
				enemy.state_timer = 0
			}
		case .HURT:
			enemy.state_timer += delta_time
			if enemy.state_timer >= ENEMY_HURT_DURATION {
				// Resume the interrupted state, but restart pursuit after being hit mid-attack.
				enemy.state = enemy.previous_state
				if enemy.state == .ATTACK {
					enemy.state = .CHASE
				}
				enemy.state_timer = 0
			}
		case .DEAD:
			enemy.state_timer += delta_time // 
			enemy.animation_frame = min(
				int(enemy.state_timer * ENEMY_DEATH_FPS),
				ENEMY_DEATH_FRAME_COUNT - 1,
			)
			if enemy.state_timer >= enemy_animation_duration(.DEAD) {
				// Remove only after the death animation has finished.
				ordered_remove(&game.enemies, enemy_index)
				continue
			}
		}

		horizontal_delta := (movement_x + enemy.knockback_velocity.x) * delta_time
		enemy.position.x += horizontal_delta
		enemy.knockback_velocity.x *= max(0, 1 - ENEMY_KNOCKBACK_DAMPING * delta_time)
		for wall in game.walls {
			enemy_right := enemy.position.x + ENEMY_WIDTH
			enemy_bottom := enemy.position.y + ENEMY_HEIGHT
			overlaps_wall :=
				enemy_right > wall.position.x &&
				enemy.position.x < wall.position.x + wall.size.x &&
				enemy_bottom > wall.position.y &&
				enemy.position.y < wall.position.y + wall.size.y
			if overlaps_wall {
				if horizontal_delta > 0 {
					enemy.position.x = wall.position.x - ENEMY_WIDTH
				} else if horizontal_delta < 0 {
					enemy.position.x = wall.position.x + wall.size.x
				}
				if horizontal_delta != 0 {
					enemy.knockback_velocity.x = 0
					if enemy.state == .PATROL {
						enemy.patrol_direction = -enemy.patrol_direction
					}
				}
			}
		}

		// Apply gravity and land on platform tops, except while dropping through one.
		previous_y := enemy.position.y
		enemy.velocity_y += GRAVITY * delta_time
		enemy.position.y += enemy.velocity_y * delta_time
		enemy.grounded = false
		for wall in game.walls {
			enemy_right := enemy.position.x + ENEMY_WIDTH
			enemy_bottom := enemy.position.y + ENEMY_HEIGHT
			previous_bottom := previous_y + ENEMY_HEIGHT
			overlaps_wall_x :=
				enemy_right > wall.position.x &&
				enemy.position.x < wall.position.x + wall.size.x
			if overlaps_wall_x && enemy.velocity_y > 0 &&
			   previous_bottom <= wall.position.y && enemy_bottom >= wall.position.y {
				enemy.position.y = wall.position.y - ENEMY_HEIGHT
				enemy.velocity_y = 0
				enemy.grounded = true
			} else if overlaps_wall_x && enemy.velocity_y < 0 &&
			          previous_y >= wall.position.y + wall.size.y &&
			          enemy.position.y <= wall.position.y + wall.size.y {
				enemy.position.y = wall.position.y + wall.size.y
				enemy.velocity_y = 0
			}
		}
		for platform in game.platforms {
			enemy_bottom := enemy.position.y + ENEMY_HEIGHT
			previous_bottom := previous_y + ENEMY_HEIGHT
			overlaps_platform :=
				enemy.position.x + ENEMY_WIDTH > platform.position.x &&
				enemy.position.x < platform.position.x + platform.size.x
			is_dropping_through := enemy.drop_through_platform_y == platform.position.y
			// Land only while descending through a platform's top edge.
			if overlaps_platform && !is_dropping_through && enemy.velocity_y >= 0 &&
			   previous_bottom <= platform.position.y && enemy_bottom >= platform.position.y {
				enemy.position.y = platform.position.y - ENEMY_HEIGHT
				enemy.velocity_y = 0
				enemy.grounded = true
			}
		}
		if enemy.drop_through_platform_y >= 0 && enemy.position.y > enemy.drop_through_platform_y {
			enemy.drop_through_platform_y = -1
		}

		// Patrol limits only apply while wandering, not while pursuing the player.
		if enemy.state == .PATROL {
			if enemy.position.x < enemy.left_bound {
				enemy.position.x = enemy.left_bound
				enemy.patrol_direction = 1
				enemy.knockback_velocity.x = max(0, enemy.knockback_velocity.x)
			} else if enemy.position.x > enemy.right_bound {
				enemy.position.x = enemy.right_bound
				enemy.patrol_direction = -1
				enemy.knockback_velocity.x = min(0, enemy.knockback_velocity.x)
			}
		}
		if enemy.position.x < 0 {
			enemy.position.x = 0
			enemy.patrol_direction = 1
			enemy.knockback_velocity.x = max(0, enemy.knockback_velocity.x)
		} else if enemy.position.x > game.level_size.x-ENEMY_WIDTH {
			enemy.position.x = game.level_size.x - ENEMY_WIDTH
			enemy.patrol_direction = -1
			enemy.knockback_velocity.x = min(0, enemy.knockback_velocity.x)
		}

		if enemy.state == .PATROL || enemy.state == .CHASE {
			enemy.animation_time += delta_time
			enemy.animation_frame = int(enemy.animation_time * ENEMY_RUN_FPS) % ENEMY_RUN_FRAME_COUNT
		}
	}
}
