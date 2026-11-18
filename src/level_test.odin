package sho_gun

import "core:testing"
import rl "vendor:raylib"

@(test)
test_load_ldtk_world :: proc(t: ^testing.T) {
	game := Game{
		platforms = make([dynamic]Platform),
		walls = make([dynamic]Solid_Wall),
		background_tiles = make([dynamic]Level_Tile),
		level_tiles = make([dynamic]Level_Tile),
		enemy_spawn_points = make([dynamic]rl.Vector2),
		sorcerer_spawn_points = make([dynamic]rl.Vector2),
	}
	defer delete(game.platforms)
	defer delete(game.walls)
	defer delete(game.background_tiles)
	defer delete(game.level_tiles)
	defer delete(game.enemy_spawn_points)
	defer delete(game.sorcerer_spawn_points)

	if !testing.expect(t, load_ldtk_level(&game, "assets/levels/world.ldtk")) {
		return
	}
	testing.expect(t, len(game.level_tiles) > 0)
	testing.expect(t, len(game.background_tiles) > 0)
	testing.expect_value(t, game.level_background.source, rl.Rectangle{53.333332, 0, 853.3333, 480})
	testing.expect_value(t, game.level_background.destination, rl.Rectangle{0, 0, 960, 540})
	testing.expect_value(t, game.level_size, rl.Vector2{960, 540})
	testing.expect(t, len(game.walls) > 0)
	testing.expect(t, len(game.platforms) > 0)
	testing.expect_value(t, len(game.enemy_spawn_points), 2)
	testing.expect_value(t, len(game.sorcerer_spawn_points), 2)
	testing.expect_value(t, game.sorcerer_spawn_points[0], rl.Vector2{440, 232})
	testing.expect_value(t, game.sorcerer_spawn_points[1], rl.Vector2{536, 280})
	testing.expect_value(t, game.player_spawn, rl.Vector2{152, 150})
	testing.expect_value(t, game.dummy_spawn, rl.Vector2{800, 376})
}

@(test)
test_sorcerer_orb_stops_homing_after_one_second :: proc(t: ^testing.T) {
	orb := Sorcerer_Orb{
		position = {},
		speed = SORCERER_ORB_SPEED,
		homing_time = SORCERER_ORB_HOMING_DURATION,
		velocity = rl.Vector2{SORCERER_ORB_SPEED, 0},
	}
	steer_sorcerer_orb(&orb, rl.Vector2{0, 10}, 1)
	testing.expect_value(t, orb.velocity, rl.Vector2{0, SORCERER_ORB_SPEED})
	testing.expect_value(t, orb.homing_time, 0)

	steer_sorcerer_orb(&orb, rl.Vector2{10, 0}, 0.1)
	testing.expect_value(t, orb.velocity, rl.Vector2{0, SORCERER_ORB_SPEED})
}

@(test)
test_camera_clamps_to_level_bounds :: proc(t: ^testing.T) {
	testing.expect_value(t, clamp_camera_axis(-100, 960, 320, 0, 1.5), 320)
	testing.expect_value(t, clamp_camera_axis(1000, 960, 320, 0, 1.5), 640)
	testing.expect_value(t, clamp_camera_axis(480, 960, 320, 0, 1.5), 480)
	testing.expect_value(t, clamp_camera_axis(0, 960, 320, 3, 1.5), 322)
}
