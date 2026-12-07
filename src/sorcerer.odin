package sho_gun

import math "core:math"
import rl "vendor:raylib"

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

// Launch an orb from the Sorcerer toward the player's current position.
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
	// Normalize the aim so the configured speed is consistent in every direction.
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

// Keep retreating Sorcerers on the support surface they currently occupy.
sorcerer_limit_to_support :: proc(game: Game, enemy: Enemy, next_x: f32) -> f32 {
	// Find the surface currently under the Sorcerer and clamp retreat to its edge.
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

// Move the Sorcerer from a hit without letting it leave its supporting surface.
apply_sorcerer_knockback :: proc(game: Game, enemy: ^Enemy, delta_time: f32) {
	if enemy.knockback_velocity.x == 0 {
		return
	}

	move_delta := enemy.knockback_velocity.x * delta_time
	max_x := max(0, game.level_size.x - SORCERER_WIDTH)
	next_x := clamp(enemy.position.x + move_delta, 0, max_x)
	for wall in game.walls {
		overlaps_y :=
			enemy.position.y + SORCERER_HEIGHT > wall.position.y &&
			enemy.position.y < wall.position.y + wall.size.y
		overlaps_x :=
			next_x + SORCERER_WIDTH > wall.position.x &&
			next_x < wall.position.x + wall.size.x
		if overlaps_x && overlaps_y {
			if move_delta > 0 {
				next_x = wall.position.x - SORCERER_WIDTH
			} else {
				next_x = wall.position.x + wall.size.x
			}
			next_x = clamp(next_x, 0, max_x)
			enemy.knockback_velocity.x = 0
			break
		}
	}
	next_x = sorcerer_limit_to_support(game, enemy^, next_x)
	enemy.position.x = next_x
	if enemy.knockback_velocity.x != 0 {
		enemy.knockback_velocity.x *= max(0, 1 - ENEMY_KNOCKBACK_DAMPING * delta_time)
	}
}

// Apply gravity and land the Sorcerer on solid walls or one-way platforms.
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

// Sorcerers retreat from the player and pause to cast.
update_sorcerer_enemy :: proc(game: ^Game, enemy: ^Enemy, delta_time: f32) -> bool {
	// Update gravity and hit knockback before choosing the next AI action.
	previous_x := enemy.position.x
	update_sorcerer_physics(game^, enemy, delta_time)
	apply_sorcerer_knockback(game^, enemy, delta_time)

	// Keep hurt and death animations from being interrupted by the normal AI.
	if enemy.state == .DEAD {
		resolve_enemy_player_horizontal_collision(game, enemy, enemy.position.x-previous_x)
		enemy.state_timer += delta_time
		enemy.animation_frame = SORCERER_FRAME_COUNT - 1
		return enemy.state_timer >= SORCERER_DEATH_DURATION
	}
	if enemy.state == .HURT {
		resolve_enemy_player_horizontal_collision(game, enemy, enemy.position.x-previous_x)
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

	attack_will_start :=
		enemy.state != .ATTACK && in_range && enemy.attack_cooldown <= 0
	// Retreat while the player is nearby, but do not move during a cast.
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
		next_x = sorcerer_limit_to_support(game^, enemy^, next_x)
		enemy.position.x = next_x
	}
	resolve_enemy_player_horizontal_collision(game, enemy, enemy.position.x-previous_x)

	// Cast once per animation, then wait for the cooldown before another orb.
	if enemy.state == .ATTACK {
		enemy.state_timer += delta_time
		enemy.animation_frame = min(
			int(enemy.state_timer * SORCERER_ANIMATION_FPS),
			SORCERER_FRAME_COUNT - 1,
		)
		if !enemy.attack_hit_applied && enemy.animation_frame >= SORCERER_CAST_FRAME {
			spawn_sorcerer_orb(game, enemy^)
			rl.PlaySound(game.sorcerer_cast_sound)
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
