package sho_gun

import "core:testing"
import rl "vendor:raylib"

@(test)
test_load_ldtk_world :: proc(t: ^testing.T) {
	game := Game{
		platforms = make([dynamic]Platform),
		spikes = make([dynamic]Spike_Hazard),
		walls = make([dynamic]Solid_Wall),
		background_tiles = make([dynamic]Level_Tile),
		level_tiles = make([dynamic]Level_Tile),
		spike_tiles = make([dynamic]Level_Tile),
		portals = make([dynamic]Level_Portal),
		enemy_spawn_points = make([dynamic]rl.Vector2),
		sorcerer_spawn_points = make([dynamic]rl.Vector2),
		gollux_spawn_points = make([dynamic]rl.Vector2),
	}
	defer delete(game.platforms)
	defer delete(game.spikes)
	defer delete(game.walls)
	defer delete(game.background_tiles)
	defer delete(game.level_tiles)
	defer delete(game.spike_tiles)
	defer delete(game.portals)
	defer delete(game.enemy_spawn_points)
	defer delete(game.sorcerer_spawn_points)
	defer delete(game.gollux_spawn_points)

	if !testing.expect(t, load_ldtk_level(&game, "assets/levels/world.ldtk", 0, -1)) {
		return
	}
	testing.expect(t, len(game.level_tiles) > 0)
	testing.expect(t, len(game.background_tiles) > 0)
	testing.expect_value(t, game.level_background.source, rl.Rectangle{53.333332, 0, 853.3333, 480})
	testing.expect_value(t, game.level_background.destination, rl.Rectangle{0, 0, 960, 540})
	testing.expect_value(t, game.level_size, rl.Vector2{960, 540})
	testing.expect_value(t, game.level_index, 0)
	testing.expect_value(t, len(game.portals), 3)
	testing.expect_value(t, game.portals[0].destination_index, 2)
	testing.expect_value(t, game.portals[1].destination_index, 1)
	testing.expect_value(t, game.portals[2].destination_index, 4)
	testing.expect_value(t, game.portals[0].position, rl.Vector2{944, 96})
	testing.expect_value(t, game.portals[1].position, rl.Vector2{944, 368})
	testing.expect(t, len(game.walls) > 0)
	testing.expect(t, len(game.platforms) > 0)
	testing.expect_value(t, len(game.enemy_spawn_points), 2)
	testing.expect_value(t, len(game.sorcerer_spawn_points), 2)
	testing.expect_value(t, game.sorcerer_spawn_points[0], rl.Vector2{440, 232})
	testing.expect_value(t, game.sorcerer_spawn_points[1], rl.Vector2{536, 280})
	testing.expect_value(t, game.player_spawn, rl.Vector2{152, 118})
}

@(test)
test_load_ldtk_spikes_as_hazards :: proc(t: ^testing.T) {
	game := Game{
		platforms = make([dynamic]Platform),
		spikes = make([dynamic]Spike_Hazard),
		walls = make([dynamic]Solid_Wall),
		background_tiles = make([dynamic]Level_Tile),
		level_tiles = make([dynamic]Level_Tile),
		spike_tiles = make([dynamic]Level_Tile),
		portals = make([dynamic]Level_Portal),
		enemy_spawn_points = make([dynamic]rl.Vector2),
		sorcerer_spawn_points = make([dynamic]rl.Vector2),
		gollux_spawn_points = make([dynamic]rl.Vector2),
	}
	defer delete(game.platforms)
	defer delete(game.spikes)
	defer delete(game.walls)
	defer delete(game.background_tiles)
	defer delete(game.level_tiles)
	defer delete(game.spike_tiles)
	defer delete(game.portals)
	defer delete(game.enemy_spawn_points)
	defer delete(game.sorcerer_spawn_points)
	defer delete(game.gollux_spawn_points)

	if !testing.expect(t, load_ldtk_level(&game, "assets/levels/world.ldtk", 2, 0)) {
		return
	}
	testing.expect_value(t, len(game.spikes), 4)
	testing.expect_value(t, game.spikes[0].position, rl.Vector2{272, 704})
	testing.expect_value(t, game.spikes[0].size, rl.Vector2{32, 16})
	testing.expect_value(t, game.spikes[1].position, rl.Vector2{256, 720})
	testing.expect(t, len(game.level_tiles) > 0)
	testing.expect_value(t, len(game.spike_tiles), 5)
	testing.expect_value(t, game.spike_tiles[0].position, rl.Vector2{272, 704})
}

@(test)
test_portal_loads_destination_player_start :: proc(t: ^testing.T) {
	game := Game{
		player = Player{health = 7, position = rl.Vector2{944, 112}},
		balance = Balance_Settings{player_health = 10},
		platforms = make([dynamic]Platform),
		spikes = make([dynamic]Spike_Hazard),
		walls = make([dynamic]Solid_Wall),
		background_tiles = make([dynamic]Level_Tile),
		level_tiles = make([dynamic]Level_Tile),
		spike_tiles = make([dynamic]Level_Tile),
		portals = make([dynamic]Level_Portal),
		enemy_spawn_points = make([dynamic]rl.Vector2),
		sorcerer_spawn_points = make([dynamic]rl.Vector2),
		gollux_spawn_points = make([dynamic]rl.Vector2),
		projectiles = make([dynamic]Projectile),
		sorcerer_orbs = make([dynamic]Sorcerer_Orb),
		impacts = make([dynamic]Impact_Effect),
		enemies = make([dynamic]Enemy),
	}
	defer delete(game.platforms)
	defer delete(game.spikes)
	defer delete(game.walls)
	defer delete(game.background_tiles)
	defer delete(game.level_tiles)
	defer delete(game.spike_tiles)
	defer delete(game.portals)
	defer delete(game.enemy_spawn_points)
	defer delete(game.sorcerer_spawn_points)
	defer delete(game.gollux_spawn_points)
	defer delete(game.projectiles)
	defer delete(game.sorcerer_orbs)
	defer delete(game.impacts)
	defer delete(game.enemies)

	if !testing.expect(t, load_ldtk_level(&game, "assets/levels/world.ldtk", 0, -1)) {
		return
	}
	game.player.position = rl.Vector2{944, 368}
	if !testing.expect(
		t,
		try_level_portal_transition(&game, "assets/levels/world.ldtk"),
	) {
		return
	}
	testing.expect_value(t, game.level_index, 1)
	testing.expect_value(t, game.player.position, rl.Vector2{48, 160})
	testing.expect_value(t, game.player.health, 7)
	game.player.position = rl.Vector2{0, 160}
	if !testing.expect(
		t,
		try_level_portal_transition(&game, "assets/levels/world.ldtk"),
	) {
		return
	}
	testing.expect_value(t, game.level_index, 0)
	testing.expect_value(t, game.player.position, rl.Vector2{896, 368})
	testing.expect_value(t, game.player.health, 7)

	game.player.position = rl.Vector2{944, 96}
	if !testing.expect(
		t,
		try_level_portal_transition(&game, "assets/levels/world.ldtk"),
	) {
		return
	}
	testing.expect_value(t, game.level_index, 2)
	testing.expect_value(t, game.player.position, rl.Vector2{48, 832})
	game.player.position = rl.Vector2{0, 832}
	if !testing.expect(
		t,
		try_level_portal_transition(&game, "assets/levels/world.ldtk"),
	) {
		return
	}
	testing.expect_value(t, game.level_index, 0)
	testing.expect_value(t, game.player.position, rl.Vector2{896, 96})
	testing.expect_value(t, game.player.health, 7)
}

@(test)
test_sorcerer_orb_stops_homing_after_one_second :: proc(t: ^testing.T) {
	orb := Sorcerer_Orb{
		position = {},
		speed = 190,
		homing_time = 1,
		velocity = rl.Vector2{190, 0},
	}
	steer_sorcerer_orb(&orb, rl.Vector2{0, 10}, 1)
	testing.expect_value(t, orb.velocity, rl.Vector2{0, 190})
	testing.expect_value(t, orb.homing_time, 0)

	steer_sorcerer_orb(&orb, rl.Vector2{10, 0}, 0.1)
	testing.expect_value(t, orb.velocity, rl.Vector2{0, 190})
}

@(test)
test_camera_clamps_to_level_bounds :: proc(t: ^testing.T) {
	testing.expect_value(t, clamp_camera_axis(-100, 960, 320, 0, 1.5), 320)
	testing.expect_value(t, clamp_camera_axis(1000, 960, 320, 0, 1.5), 640)
	testing.expect_value(t, clamp_camera_axis(480, 960, 320, 0, 1.5), 480)
	testing.expect_value(t, clamp_camera_axis(0, 960, 320, 3, 1.5), 322)
}
