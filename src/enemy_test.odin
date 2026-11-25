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
