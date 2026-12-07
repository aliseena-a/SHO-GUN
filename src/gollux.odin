package sho_gun

import math "core:math"
import rl "vendor:raylib"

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

// Choose the proper strip cell width and offset for each Gollux animation.
gollux_animation_source :: proc(state: Enemy_State, frame: int) -> rl.Rectangle {
	frame_count := GOLLUX_IDLE_FRAME_COUNT
	cell_width := GOLLUX_IDLE_FRAME_WIDTH
	source_offset := 0
	// Animation sheets use different cell spacing for idle and padded actions.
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

// Check range, vertical overlap, and facing when a direction is supplied.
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

// Gollux pursues slowly, attacks without interruption, and blocks the player.
update_gollux_enemy :: proc(game: ^Game, enemy: ^Enemy, delta_time: f32) -> bool {
	// Keep the final death frame visible until the removal timer ends.
	if enemy.state == .DEAD {
		enemy.state_timer += delta_time
		enemy.animation_frame = GOLLUX_HIT_FRAME_COUNT - 1
		return enemy.state_timer >= GOLLUX_DEATH_DURATION
	}
	// Hurt and attack animations finish before chase logic can change their state.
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
				dimensions := enemy_size(enemy^)
				damage_player(
					game,
					GOLLUX_ATTACK_DAMAGE,
					rl.Vector2{
						enemy.position.x + dimensions.x / 2,
						enemy.position.y + dimensions.y / 2,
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

	// Start an attack only when close enough and its cooldown has finished.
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

	// When not attacking, approach the player while respecting walls and body blocking.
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

	// Gravity and vertical collisions keep Gollux on the level's surfaces.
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
