package sho_gun

import "core:testing"
import rl "vendor:raylib"

@(test)
test_ldtk_ammo_entities_load_as_pickups :: proc(t: ^testing.T) {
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
		ammo_pickups = make([dynamic]Ammo_Pickup),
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
	defer delete(game.ammo_pickups)

	if !testing.expect(t, load_ldtk_level(&game, "assets/levels/world.ldtk", 1, 0)) {
		return
	}
	testing.expect_value(t, len(game.ammo_pickups), 3)
	testing.expect_value(t, game.ammo_pickups[0].position, rl.Vector2{240, 112})
	testing.expect_value(t, game.ammo_pickups[0].size, rl.Vector2{16, 16})
}

@(test)
test_ammo_pickup_fills_to_capacity_and_waits_when_full :: proc(t: ^testing.T) {
	game := Game{
		player = Player{position = rl.Vector2{20, 20}},
		balance = Balance_Settings{
			shotgun_max_ammo = 48,
			shotgun_pickup_amount = 6,
		},
		shotgun_ammo = 44,
		ammo_pickups = make([dynamic]Ammo_Pickup),
	}
	defer delete(game.ammo_pickups)
	append(&game.ammo_pickups, Ammo_Pickup{
		position = rl.Vector2{28, 28},
		size = rl.Vector2{16, 16},
	})

	testing.expect(t, try_collect_ammo(&game))
	testing.expect_value(t, game.shotgun_ammo, 48)
	testing.expect_value(t, len(game.ammo_pickups), 0)

	append(&game.ammo_pickups, Ammo_Pickup{
		position = rl.Vector2{28, 28},
		size = rl.Vector2{16, 16},
	})
	testing.expect(t, !try_collect_ammo(&game))
	testing.expect_value(t, len(game.ammo_pickups), 1)

	game.shotgun_ammo = 0
	testing.expect(t, try_collect_ammo(&game))
	testing.expect_value(t, game.shotgun_ammo, 6)
	testing.expect_value(t, len(game.ammo_pickups), 0)
}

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
	testing.expect_value(t, game.level_background.texture_index, LEVEL_BACKGROUND_2_INDEX)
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
test_key_pickup_unlocks_boss_entrance_and_transports_to_boss_location :: proc(t: ^testing.T) {
	game := Game{
		player = Player{health = 2},
		balance = Balance_Settings{player_health = 3},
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

	if !testing.expect(t, load_ldtk_level(&game, "assets/levels/world.ldtk", 1, 0)) {
		return
	}
	testing.expect(t, game.key_available)
	testing.expect_value(t, game.key_position, rl.Vector2{1184, 704})
	testing.expect_value(t, game.key_size, rl.Vector2{16, 16})

	game.player.position = game.key_position
	game.boss_entrance_available = true
	game.boss_entrance_position = game.key_position
	game.boss_entrance_size = game.key_size
	testing.expect(t, !try_begin_boss_entrance_transition(&game))
	game.boss_entrance_available = false
	testing.expect(t, try_collect_key(&game))
	testing.expect(t, game.has_key)
	testing.expect(t, !game.key_available)

	if !testing.expect(t, load_ldtk_level(&game, "assets/levels/world.ldtk", 3, 2)) {
		return
	}
	testing.expect(t, game.boss_entrance_available)
	testing.expect_value(t, game.boss_entrance_position, rl.Vector2{496, 528})
	game.player.position = game.boss_entrance_position
	testing.expect(t, try_begin_boss_entrance_transition(&game))
	advance_boss_entrance_transition(&game, "assets/levels/world.ldtk", BOSS_FADE_DURATION)
	testing.expect_value(t, game.boss_transition_phase, Boss_Transition_Phase.BLACK_HOLD)
	testing.expect_value(t, game.level_index, 3)

	advance_boss_entrance_transition(&game, "assets/levels/world.ldtk", BOSS_BLACK_HOLD_DURATION)
	testing.expect_value(t, game.level_index, BOSS_DESTINATION_LEVEL)
	testing.expect_value(t, game.player.position, rl.Vector2{137, 358})
	testing.expect_value(t, game.player.health, 2)
	testing.expect(t, !game.has_key)
	testing.expect_value(t, game.boss_transition_phase, Boss_Transition_Phase.FADE_IN)
}

@(test)
test_level_six_spawn_and_starting_teleport :: proc(t: ^testing.T) {
	game := Game{
		player = Player{health = 2},
		balance = Balance_Settings{player_health = 3},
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

	if !testing.expect(t, load_ldtk_level(&game, "assets/levels/world.ldtk", STARTING_LEVEL_INDEX, -1)) {
		return
	}
	testing.expect_value(t, game.player_spawn, rl.Vector2{169, 278})
	testing.expect(t, game.starting_teleport_available)
	testing.expect_value(t, game.starting_teleport_position, rl.Vector2{752, 320})
	testing.expect_value(t, game.level_background.texture_index, LEVEL_BACKGROUND_1_INDEX)

	game.player.position = game.starting_teleport_position
	if !testing.expect(t, try_starting_teleport(&game)) {
		return
	}
	testing.expect_value(t, game.starting_teleport_phase, Starting_Teleport_Phase.FADE_OUT)
	testing.expect_value(t, game.level_index, STARTING_LEVEL_INDEX)
	advance_starting_teleport(&game, "assets/levels/world.ldtk", STARTING_TELEPORT_FADE_DURATION)
	testing.expect_value(t, game.level_index, STARTING_ZONE_LEVEL_INDEX)
	testing.expect_value(t, game.player.position, rl.Vector2{288, 32})
	testing.expect_value(t, game.player.health, 2)
	testing.expect_value(t, game.level_background.texture_index, LEVEL_BACKGROUND_4B_INDEX)
	testing.expect_value(t, game.starting_teleport_phase, Starting_Teleport_Phase.FADE_IN)
	advance_starting_teleport(&game, "assets/levels/world.ldtk", STARTING_TELEPORT_FADE_DURATION)
	testing.expect_value(t, game.starting_teleport_phase, Starting_Teleport_Phase.NONE)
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
