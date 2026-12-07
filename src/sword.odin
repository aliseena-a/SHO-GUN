package sho_gun

import math "core:math"
import rl "vendor:raylib"

SWORD_SWING_FPS :: 32.0
SWORD_GROUP_FPS :: 40.0
SWORD_SLASH_HALF_ANGLE_COS :: 0.35
SLASH_EFFECT_FRAME_COUNT :: 6
SLASH_EFFECT_FPS :: 24.0
SLASH_EFFECT_DURATION :: f32(SLASH_EFFECT_FRAME_COUNT) / SLASH_EFFECT_FPS
GROUP_SLASH_EFFECT_DURATION :: f32(ARMED_GROUP_FRAME_COUNT) / SWORD_GROUP_FPS
RIGHT_SLASH_FRAME :: 6
LEFT_SLASH_FRAME :: 6
UP_SLASH_FRAME :: 6
DOWN_SLASH_FRAME :: 6
GROUP_SLASH_FRAME :: 2

// Get the duration and effect frame timing for each slash type.
sword_slash_duration :: proc(slash_type: Slash_Type) -> f32 {
	// Group slashes have more frames than the single-swing animations.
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

// Convert the aim direction into one of the four swing animations.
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

// Start a slash and save its aim so animation and damage stay aligned.
start_sword_slash :: proc(game: ^Game, slash_type: Slash_Type, aim_direction: rl.Vector2, aim_angle: f32) {
	// Save one attack's type and aim so the animation and hit direction match.
	cooldown: f32
	switch slash_type {
	case .LIGHT:
		cooldown = game.balance.sword_light_cooldown
	case .REGULAR:
		cooldown = game.balance.sword_regular_cooldown
	case .GROUP:
		cooldown = game.balance.sword_group_cooldown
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
	rl.PlaySound(game.sword_swing_sound)
}

// Damage enemies inside the active slash's range and direction.
damage_enemies_with_sword :: proc(game: ^Game) {
	// Choose range and damage from the selected slash type.
	player_center := rl.Vector2{
		game.player.position.x + f32(PLAYER_WIDTH) / 2,
		game.player.position.y + f32(PLAYER_HEIGHT) / 2,
	}
	aim_direction := game.sword_attack_aim_direction
	damage := game.balance.sword_light_damage
	range := game.balance.sword_light_range
	if game.slash_type == .REGULAR {
		damage = game.balance.sword_regular_damage
		range = game.balance.sword_regular_range
	} else if game.slash_type == .GROUP {
		damage = game.balance.sword_group_damage
		range = game.balance.sword_group_range
	}
	// Check each living enemy against both slash range and aim direction.
	for enemy_index := len(game.enemies) - 1; enemy_index >= 0; enemy_index -= 1 {
		enemy := &game.enemies[enemy_index]
		if enemy.state == .DEAD {
			continue
		}
		enemy_dimensions := enemy_size(enemy^)
		enemy_center := rl.Vector2{
			enemy.position.x + enemy_dimensions.x / 2,
			enemy.position.y + enemy_dimensions.y / 2,
		}
		to_enemy := rl.Vector2{
			enemy_center.x - player_center.x,
			enemy_center.y - player_center.y,
		}
		distance := math.sqrt(to_enemy.x * to_enemy.x + to_enemy.y * to_enemy.y)
		if distance <= range && distance > 0 {
			dot := (to_enemy.x * aim_direction.x + to_enemy.y * aim_direction.y) / distance
			if dot >= SWORD_SLASH_HALF_ANGLE_COS {
				damage_enemy(game, enemy, damage, aim_direction.x)
				trigger_screen_shake(game, 3)
			}
		}
	}
	if game.boss.active && game.boss.health > 0 {
		// Measure range to the nearest point on the large boss hurtbox, not its center.
		boss_box := boss_hurtbox(game.boss)
		closest_point := rl.Vector2{
			clamp(player_center.x, boss_box.x, boss_box.x + boss_box.width),
			clamp(player_center.y, boss_box.y, boss_box.y + boss_box.height),
		}
		to_boss := rl.Vector2{
			closest_point.x - player_center.x,
			closest_point.y - player_center.y,
		}
		distance := math.sqrt(to_boss.x * to_boss.x + to_boss.y * to_boss.y)
		if distance == 0 {
			to_boss = rl.Vector2{
				boss_box.x + boss_box.width / 2 - player_center.x,
				boss_box.y + boss_box.height / 2 - player_center.y,
			}
			distance = math.sqrt(to_boss.x * to_boss.x + to_boss.y * to_boss.y)
		}
		if distance <= range && distance > 0 {
			dot := (to_boss.x * aim_direction.x + to_boss.y * aim_direction.y) / distance
			if dot >= SWORD_SLASH_HALF_ANGLE_COS {
				damage_boss(game, &game.boss, FIRE_DEMON_SWORD_DAMAGE, aim_direction.x)
				trigger_screen_shake(game, 3)
			}
		}
	}
}

// Advance the swing and trigger its visual effect and damage on time.
update_sword_attack :: proc(game: ^Game, delta_time: f32) {
	// Expire the visual slash separately from the player's swing animation.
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
	// Apply damage once when the swing reaches its authored impact frame.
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

// Translate mouse clicks and holds into the three sword attack types.
handle_sword_input :: proc(game: ^Game, aim_direction: rl.Vector2, aim_angle: f32, delta_time: f32) {
	// Ignore mouse attack input when the shotgun is selected.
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
		if game.left_click_hold_time >= game.balance.sword_hold_threshold {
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
