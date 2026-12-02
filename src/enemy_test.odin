package sho_gun

import "core:testing"
import rl "vendor:raylib"

@(test)
test_sorcerer_slowly_retreats_from_player_and_stops_at_walls :: proc(t: ^testing.T) {
	game := Game{
		player = Player{position = rl.Vector2{220, 100}},
		level_size = rl.Vector2{960, 540},
		balance = Balance_Settings{
			sorcerer_detection_range = 300,
			sorcerer_detection_vertical_range = 300,
			sorcerer_retreat_speed = 18,
		},
		platforms = make([dynamic]Platform),
		walls = make([dynamic]Solid_Wall),
	}
	defer delete(game.platforms)
	defer delete(game.walls)

	append(&game.platforms, Platform{
		position = rl.Vector2{0, 140},
		size = rl.Vector2{200, 16},
	})
	enemy := Enemy{
		position = rl.Vector2{100, 100},
		state = .IDLE,
		attack_cooldown = 10,
	}

	update_sorcerer_enemy(&game, &enemy, 0.5)
	testing.expect_value(t, enemy.position.x, 91)

	enemy.position.x = 100
	append(&game.walls, Solid_Wall{
		position = rl.Vector2{85, 100},
		size = rl.Vector2{10, 50},
	})
	update_sorcerer_enemy(&game, &enemy, 0.5)
	testing.expect_value(t, enemy.position.x, 95)

	game.player.position.x = 600
	update_sorcerer_enemy(&game, &enemy, 1)
	testing.expect_value(t, enemy.position.x, 95)
}

@(test)
test_sorcerer_gravity_platform_edge_and_cast_pause :: proc(t: ^testing.T) {
	game := Game{
		player = Player{position = rl.Vector2{800, 450}},
		level_size = rl.Vector2{960, 540},
		balance = Balance_Settings{
			sorcerer_detection_range = 300,
			sorcerer_detection_vertical_range = 300,
			sorcerer_retreat_speed = 18,
			sorcerer_orb_speed = 190,
			sorcerer_orb_radius = 7,
			sorcerer_orb_homing_duration = 1,
			sorcerer_orb_lifetime = 6,
		},
		platforms = make([dynamic]Platform),
		walls = make([dynamic]Solid_Wall),
		sorcerer_orbs = make([dynamic]Sorcerer_Orb),
	}
	defer delete(game.platforms)
	defer delete(game.walls)
	defer delete(game.sorcerer_orbs)

	append(&game.platforms, Platform{
		position = rl.Vector2{90, 100},
		size = rl.Vector2{50, 16},
	})
	enemy := Enemy{
		position = rl.Vector2{100, 0},
		state = .IDLE,
		attack_cooldown = 10,
	}

	update_sorcerer_enemy(&game, &enemy, 0.5)
	testing.expect_value(t, enemy.position.y, 60)
	testing.expect(t, enemy.grounded)

	game.player.position = rl.Vector2{300, 60}
	for _ in 0..<100 {
		update_sorcerer_enemy(&game, &enemy, 0.1)
	}
	testing.expect(t, enemy.grounded)
	testing.expect_value(t, enemy.position.x, 90)
	testing.expect_value(t, enemy.position.y, 60)

	enemy.state = .ATTACK
	enemy.state_timer = 0
	enemy.attack_hit_applied = false
	position_before_cast := enemy.position.x
	update_sorcerer_enemy(&game, &enemy, 0.6)
	testing.expect_value(t, enemy.position.x, position_before_cast)
	testing.expect_value(t, len(game.sorcerer_orbs), 1)
}

@(test)
test_enemy1_gets_light_knockback_when_damaged :: proc(t: ^testing.T) {
	game := Game{
		player = Player{position = rl.Vector2{300, 100}},
		level_size = rl.Vector2{960, 540},
		enemies = make([dynamic]Enemy),
	}
	defer delete(game.enemies)
	append(&game.enemies, Enemy{
		position = rl.Vector2{100, 100},
		health = 6,
		max_health = 6,
		state = .CHASE,
		patrol_direction = -1,
	})

	damage_enemy(&game.enemies[0], 1, 1)
	testing.expect_value(t, game.enemies[0].knockback_velocity.x, ENEMY_KNOCKBACK_SPEED)
	update_enemies(&game, 0.1)
	testing.expect_value(t, game.enemies[0].position.x, 100 + ENEMY_KNOCKBACK_SPEED * 0.1)
}

@(test)
test_sorcerer_gets_light_knockback_when_damaged :: proc(t: ^testing.T) {
	game := Game{
		player = Player{position = rl.Vector2{300, 100}},
		level_size = rl.Vector2{960, 540},
	}
	enemy := Enemy{
		position = rl.Vector2{100, 100},
		health = 6,
		max_health = 6,
		is_sorcerer = true,
		state = .ATTACK,
		patrol_direction = -1,
	}

	damage_enemy(&enemy, 1, 1)
	testing.expect_value(t, enemy.state, Enemy_State.HURT)
	testing.expect_value(t, enemy.knockback_velocity.x, ENEMY_KNOCKBACK_SPEED)
	update_sorcerer_enemy(&game, &enemy, 0.1)
	testing.expect_value(t, enemy.position.x, 100 + ENEMY_KNOCKBACK_SPEED * 0.1)
}

@(test)
test_gollux_moves_slowly_and_damages_player_with_attack :: proc(t: ^testing.T) {
	game := Game{
		player = Player{position = rl.Vector2{300, 100}, health = 3},
		level_size = rl.Vector2{960, 540},
		balance = Balance_Settings{
			gollux_health = 12,
			gollux_speed = 20,
			gollux_detection_range = 300,
			gollux_attack_range = 50,
			gollux_attack_cooldown = 3,
		},
		walls = make([dynamic]Solid_Wall),
		platforms = make([dynamic]Platform),
	}
	defer delete(game.walls)
	defer delete(game.platforms)
	append(&game.platforms, Platform{
		position = rl.Vector2{0, 100 + GOLLUX_HEIGHT},
		size = rl.Vector2{400, 16},
	})

	enemy := Enemy{
		position = rl.Vector2{100, 100},
		health = 12,
		max_health = 12,
		is_gollux = true,
		state = .IDLE,
	}
	update_gollux_enemy(&game, &enemy, 0.5)
	testing.expect_value(t, enemy.position.x, 110)
	testing.expect_value(t, game.player.health, 3)

	// This is outside the configured center-to-center range, but inside the
	// Gollux's width-adjusted melee range.
	enemy.position.x = 100
	enemy.position.y = 100
	game.player.position.x = enemy.position.x + GOLLUX_WIDTH + 15
	enemy.attack_cooldown = 0
	update_gollux_enemy(&game, &enemy, 0.1)
	testing.expect_value(t, enemy.state, Enemy_State.ATTACK)
	testing.expect_value(t, game.player.health, 3)

	update_gollux_enemy(&game, &enemy, f32(GOLLUX_ATTACK_HIT_FRAME) / GOLLUX_ATTACK_FPS)
	testing.expect_value(t, game.player.health, 2)
	testing.expect_value(t, enemy.attack_hit_applied, true)

	update_gollux_enemy(&game, &enemy, 0.1)
	testing.expect_value(t, game.player.health, 2)
}

@(test)
test_gollux_body_blocks_player_without_damage :: proc(t: ^testing.T) {
	game := Game{
		player = Player{position = rl.Vector2{40, 100}, health = 3},
		enemies = make([dynamic]Enemy),
	}
	defer delete(game.enemies)
	append(&game.enemies, Enemy{
		position = rl.Vector2{60, 100},
		is_gollux = true,
	})

	resolve_player_gollux_horizontal_collisions(&game, 10)
	testing.expect_value(t, game.player.position.x, 30)
	testing.expect_value(t, game.player.health, 3)
}

@(test)
test_gollux_keeps_attacking_when_hit :: proc(t: ^testing.T) {
	game := Game{
		player = Player{
			position = rl.Vector2{100 + GOLLUX_WIDTH + 15, 100},
			health = 3,
		},
		balance = Balance_Settings{
			gollux_attack_range = 50,
		},
	}
	enemy := Enemy{
		position = rl.Vector2{100, 100},
		health = 12,
		max_health = 12,
		is_gollux = true,
		state = .ATTACK,
		state_timer = 0.1,
		animation_frame = 1,
		patrol_direction = 1,
	}

	damage_enemy(&enemy, 1, 1)
	testing.expect_value(t, enemy.health, 11)
	testing.expect_value(t, enemy.state, Enemy_State.ATTACK)
	testing.expect_value(t, enemy.state_timer, 0.1)
	testing.expect_value(t, enemy.animation_frame, 1)
	testing.expect(t, enemy.hit_flash_timer > 0)

	update_gollux_enemy(
		&game,
		&enemy,
		f32(GOLLUX_ATTACK_HIT_FRAME) / GOLLUX_ATTACK_FPS,
	)
	testing.expect_value(t, game.player.health, 2)
	testing.expect(t, enemy.attack_hit_applied)
}

@(test)
test_gollux_chase_animation_does_not_toggle_near_stop_distance :: proc(t: ^testing.T) {
	game := Game{
		player = Player{position = rl.Vector2{
			100 + GOLLUX_WIDTH / 2 + 65 - f32(PLAYER_WIDTH) / 2,
			100,
		}},
		level_size = rl.Vector2{960, 540},
		balance = Balance_Settings{
			gollux_speed = 20,
			gollux_detection_range = 300,
			gollux_attack_range = 56,
			gollux_attack_cooldown = 10,
		},
		walls = make([dynamic]Solid_Wall),
		platforms = make([dynamic]Platform),
	}
	defer delete(game.walls)
	defer delete(game.platforms)

	enemy := Enemy{
		position = rl.Vector2{100, 100},
		state = .IDLE,
		attack_cooldown = 10,
		patrol_direction = -1,
	}
	update_gollux_enemy(&game, &enemy, 0.1)
	testing.expect_value(t, enemy.state, Enemy_State.CHASE)
	testing.expect_value(t, enemy.patrol_direction, 1)

	game.player.position.x =
		enemy.position.x + GOLLUX_WIDTH / 2 + 56 - f32(PLAYER_WIDTH) / 2
	update_gollux_enemy(&game, &enemy, 0.1)
	testing.expect_value(t, enemy.state, Enemy_State.CHASE)
}

@(test)
test_gollux_animation_frames_skip_transparent_sheet_padding :: proc(t: ^testing.T) {
	move_frame := gollux_animation_source(.CHASE, 1)
	testing.expect_value(t, move_frame.x, 512)
	testing.expect_value(t, move_frame.width, 128)

	attack_frame := gollux_animation_source(.ATTACK, 18)
	testing.expect_value(t, attack_frame.x, 7040)

	hit_frame := gollux_animation_source(.HURT, 3)
	testing.expect_value(t, hit_frame.x, 1280)
}
