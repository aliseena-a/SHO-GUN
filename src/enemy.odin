package sho_gun

import math "core:math"
import rl "vendor:raylib"

ENEMY_HIT_FLASH_DURATION :: 0.12
ENEMY_KNOCKBACK_SPEED :: 45.0
ENEMY_KNOCKBACK_DAMPING :: 8.0

// Make surviving enemies slow down as their health gets low.
update_enemy_speed :: proc(enemy: ^Enemy) {
	enemy.speed = enemy.base_speed * enemy.health / enemy.max_health
}

// Return the collision size for the enemy's specific type.
enemy_size :: proc(enemy: Enemy) -> rl.Vector2 {
	if enemy.is_gollux {
		return rl.Vector2{GOLLUX_WIDTH, GOLLUX_HEIGHT}
	}
	if enemy.is_sorcerer {
		return rl.Vector2{SORCERER_WIDTH, SORCERER_HEIGHT}
	}
	return rl.Vector2{ENEMY_WIDTH, ENEMY_HEIGHT}
}

// Keep enemy movement from carrying a living enemy through the player.
resolve_enemy_player_horizontal_collision :: proc(game: ^Game, enemy: ^Enemy, horizontal_delta: f32) {
	if enemy.state == .DEAD {
		return
	}
	size := enemy_size(enemy^)
	overlaps_y :=
		enemy.position.y + size.y > game.player.position.y &&
		enemy.position.y < game.player.position.y + f32(PLAYER_HEIGHT)
	overlaps_x :=
		enemy.position.x + size.x > game.player.position.x &&
		enemy.position.x < game.player.position.x + f32(PLAYER_WIDTH)
	if !overlaps_x || !overlaps_y {
		return
	}

	player_center := game.player.position.x + f32(PLAYER_WIDTH) / 2
	enemy_center := enemy.position.x + size.x / 2
	if horizontal_delta > 0 && enemy_center < player_center {
		enemy.position.x = game.player.position.x - size.x
	} else if horizontal_delta < 0 && enemy_center > player_center {
		enemy.position.x = game.player.position.x + f32(PLAYER_WIDTH)
	} else if enemy_center < player_center {
		enemy.position.x = game.player.position.x - size.x
	} else {
		enemy.position.x = game.player.position.x + f32(PLAYER_WIDTH)
	}
	enemy.knockback_velocity.x = 0
}

// Shared hit handling keeps flashes and damage states consistent across enemies.
damage_enemy :: proc(game: ^Game, enemy: ^Enemy, damage: f32, hit_direction_x: f32) {
	// Ignore hits that cannot affect a living enemy.
	if enemy.state == .DEAD || damage <= 0 {
		return
	}
	rl.PlaySound(game.enemy_hit_sound)
	enemy.hit_flash_timer = ENEMY_HIT_FLASH_DURATION
	if !enemy.is_gollux {
		knockback_direction := f32(1)
		if math.abs(enemy.patrol_direction) > 0.1 {
			knockback_direction = 1 if enemy.patrol_direction > 0 else -1
		}
		if math.abs(hit_direction_x) > 0.1 {
			knockback_direction = 1 if hit_direction_x > 0 else -1
		}
		enemy.knockback_velocity.x = knockback_direction * ENEMY_KNOCKBACK_SPEED
	}

	enemy.health -= damage
	// Dead enemies use their death animation instead of entering the hurt state.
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
