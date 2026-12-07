package sho_gun

import math "core:math"
import rl "vendor:raylib"

ENEMY_WIDTH :: 26.0
ENEMY_HEIGHT :: 30.0
ENEMY_HURT_DURATION :: 0.12
ENEMY_ATTACK_HIT_FRAME :: 8
ENEMY_ATTACK_HIT_END_FRAME :: 11
ENEMY_ATTACK_FOLLOWUP_FRAME :: 16
ENEMY_ATTACK_FOLLOWUP_END_FRAME :: 19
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

// Convert frame counts to durations for state-transition timing.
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

// Update Knight patrol, chase, attacks, and platform movement.
update_enemies :: proc(game: ^Game, delta_time: f32) {
	player_center := rl.Vector2{
		game.player.position.x + f32(PLAYER_WIDTH) / 2,
		game.player.position.y + f32(PLAYER_HEIGHT) / 2,
	}

	for enemy_index := len(game.enemies) - 1; enemy_index >= 0; enemy_index -= 1 {
		enemy := &game.enemies[enemy_index]
		enemy.hit_flash_timer = max(0, enemy.hit_flash_timer - delta_time)
		enemy.attack_cooldown = max(0, enemy.attack_cooldown - delta_time)
		enemy.jump_cooldown = max(0, enemy.jump_cooldown - delta_time)

		// Each enemy type has its own update function; remove finished animations here.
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

		enemy_center := rl.Vector2{
			enemy.position.x + ENEMY_WIDTH / 2,
			enemy.position.y + ENEMY_HEIGHT / 2,
		}
		to_player := rl.Vector2{player_center.x - enemy_center.x, player_center.y - enemy_center.y}
		distance := math.sqrt(to_player.x * to_player.x + to_player.y * to_player.y)
		// Track the player with separate horizontal and vertical detection limits.
		player_detected :=
			math.abs(to_player.x) <= game.balance.knight_aggro_range &&
			math.abs(to_player.y) <= game.balance.knight_aggro_vertical_range
		movement_x := f32(0)

		// Chase enemies can jump up to the player or drop through a platform below them.
		if enemy.state == .CHASE && player_detected && enemy.grounded {
			if to_player.y < -game.balance.knight_drop_threshold && enemy.jump_cooldown == 0 {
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
			} else if to_player.y > game.balance.knight_drop_threshold {
				enemy.jump_reaction_timer = -1
				for platform in game.platforms {
					enemy_bottom := enemy.position.y + ENEMY_HEIGHT
					overlaps_platform :=
						enemy.position.x + ENEMY_WIDTH > platform.position.x &&
						enemy.position.x < platform.position.x + platform.size.x
					if overlaps_platform && math.abs(enemy_bottom-platform.position.y) <= 1.5 {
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

		// Each state decides behavior first; shared movement and collisions run afterward.
		// Decide whether to idle, patrol, chase, attack, recover, or die.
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
			} else if enemy.position.x < enemy.left_bound {
				enemy.patrol_direction = 1
				movement_x = enemy.speed
			} else if enemy.position.x > enemy.right_bound {
				enemy.patrol_direction = -1
				movement_x = -enemy.speed
			} else {
				movement_x = enemy.speed * enemy.patrol_direction
			}
		case .CHASE:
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
				enemy.state = .ATTACK
				enemy.patrol_direction = 1 if to_player.x >= 0 else -1
				enemy.state_timer = 0
				enemy.animation_time = 0
				enemy.animation_frame = 0
				enemy.attack_hit_applied = false
				enemy.attack_followup_hit_applied = false
			} else if math.abs(to_player.x) > game.balance.knight_attack_range * 0.6 {
				enemy.patrol_direction = 1 if to_player.x >= 0 else -1
				movement_x = enemy.speed * enemy.patrol_direction
			}
		case .ATTACK:
			enemy.state_timer += delta_time
			enemy.animation_time = enemy.state_timer
			enemy.animation_frame = min(
				int(enemy.animation_time * ENEMY_ATTACK_FPS),
				ENEMY_ATTACK_FRAME_COUNT - 1,
			)
			first_strike_active :=
				enemy.animation_frame >= ENEMY_ATTACK_HIT_FRAME &&
				enemy.animation_frame <= ENEMY_ATTACK_HIT_END_FRAME
			followup_strike_active :=
				enemy.animation_frame >= ENEMY_ATTACK_FOLLOWUP_FRAME &&
				enemy.animation_frame <= ENEMY_ATTACK_FOLLOWUP_END_FRAME
			if first_strike_active && !enemy.attack_hit_applied {
				if distance <= game.balance.knight_attack_range + 12 &&
				   game.player.damage_cooldown <= 0 {
					rl.PlaySound(game.knight_attack_sound)
					damage_player(
						game,
						game.balance.knight_attack_damage,
						rl.Vector2{
							enemy.position.x + f32(ENEMY_WIDTH) / 2,
							enemy.position.y + f32(ENEMY_HEIGHT) / 2,
						},
					)
					game.player.damage_cooldown = 0.18
					trigger_screen_shake(game, 4)
					enemy.attack_hit_applied = true
				}
			} else if enemy.animation_frame > ENEMY_ATTACK_HIT_END_FRAME {
				enemy.attack_hit_applied = true
			}
			if followup_strike_active && !enemy.attack_followup_hit_applied {
				if distance <= game.balance.knight_attack_range + 12 &&
				   game.player.damage_cooldown <= 0 {
					rl.PlaySound(game.knight_attack_sound)
					damage_player(
						game,
						game.balance.knight_attack_damage,
						rl.Vector2{
							enemy.position.x + f32(ENEMY_WIDTH) / 2,
							enemy.position.y + f32(ENEMY_HEIGHT) / 2,
						},
					)
					game.player.damage_cooldown = 0.18
					trigger_screen_shake(game, 4)
					enemy.attack_followup_hit_applied = true
				}
			} else if enemy.animation_frame > ENEMY_ATTACK_FOLLOWUP_END_FRAME {
				enemy.attack_followup_hit_applied = true
			}
			if enemy.state_timer >= enemy_animation_duration(.ATTACK) {
				enemy.state = .CHASE
				enemy.attack_cooldown = game.balance.knight_attack_cooldown
				enemy.state_timer = 0
			}
		case .HURT:
			enemy.state_timer += delta_time
			if enemy.state_timer >= ENEMY_HURT_DURATION {
				enemy.state = enemy.previous_state
				if enemy.state == .ATTACK {
					enemy.state = .CHASE
				}
				enemy.state_timer = 0
			}
		case .DEAD:
			enemy.state_timer += delta_time
			enemy.animation_frame = min(
				int(enemy.state_timer * ENEMY_DEATH_FPS),
				ENEMY_DEATH_FRAME_COUNT - 1,
			)
			if enemy.state_timer >= enemy_animation_duration(.DEAD) {
				ordered_remove(&game.enemies, enemy_index)
				continue
			}
		}

		// Apply the chosen movement and knockback, then keep the enemy out of walls.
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
		resolve_enemy_player_horizontal_collision(game, enemy, horizontal_delta)

		// Apply gravity and resolve vertical contacts with solids and one-way platforms.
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

		// Clamp patrol movement to its assigned platform and the level bounds.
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
