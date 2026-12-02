package sho_gun

import "core:testing"
import rl "vendor:raylib"

new_level_test_game :: proc() -> Game {
	return Game{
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
		projectiles = make([dynamic]Projectile),
		sorcerer_orbs = make([dynamic]Sorcerer_Orb),
		impacts = make([dynamic]Impact_Effect),
		enemies = make([dynamic]Enemy),
	}
}

delete_level_test_game :: proc(game: ^Game) {
	delete(game.platforms)
	delete(game.spikes)
	delete(game.walls)
	delete(game.background_tiles)
	delete(game.level_tiles)
	delete(game.spike_tiles)
	delete(game.portals)
	delete(game.enemy_spawn_points)
	delete(game.sorcerer_spawn_points)
	delete(game.gollux_spawn_points)
	delete(game.ammo_pickups)
	delete(game.projectiles)
	delete(game.sorcerer_orbs)
	delete(game.impacts)
	delete(game.enemies)
}

@(test)
test_ldtk_ammo_entities_load_as_pickups :: proc(t: ^testing.T) {
	game := new_level_test_game()
	defer delete_level_test_game(&game)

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
	game := new_level_test_game()
	defer delete_level_test_game(&game)

	if !testing.expect(t, load_ldtk_level(&game, "assets/levels/world.ldtk", 0, 1)) {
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
	testing.expect_value(t, len(game.enemy_spawn_points), 1)
	testing.expect_value(t, len(game.sorcerer_spawn_points), 1)
	testing.expect_value(t, game.sorcerer_spawn_points[0], rl.Vector2{552, 264})
	testing.expect_value(t, len(game.gollux_spawn_points), 1)
	testing.expect_value(t, game.player_spawn, rl.Vector2{896, 368})
}

@(test)
test_load_ldtk_spikes_as_hazards :: proc(t: ^testing.T) {
	game := new_level_test_game()
	defer delete_level_test_game(&game)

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
	game := new_level_test_game()
	defer delete_level_test_game(&game)
	game.player = Player{health = 7, position = rl.Vector2{896, 368}}
	game.balance.player_health = 10

	if !testing.expect(t, load_ldtk_level(&game, "assets/levels/world.ldtk", 0, 1)) {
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
	game := new_level_test_game()
	defer delete_level_test_game(&game)
	game.player.health = 2
	game.balance.player_health = 3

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
	testing.expect_value(t, game.player.position, rl.Vector2{121, 390})
	testing.expect_value(t, game.player.health, 2)
	testing.expect(t, game.boss_spawn_found)
	testing.expect_value(t, game.boss_spawn, rl.Vector2{440, 448})
	testing.expect(t, game.boss.active)
	testing.expect_value(t, game.boss.health, FIRE_DEMON_HEALTH)
	testing.expect_value(t, game.boss.animation, Boss_Animation.TAUNT)
	testing.expect(t, !game.has_key)
	testing.expect_value(t, game.boss_transition_phase, Boss_Transition_Phase.FADE_IN)
}

@(test)
test_level_six_spawn_and_starting_teleport :: proc(t: ^testing.T) {
	game := new_level_test_game()
	defer delete_level_test_game(&game)
	game.player.health = 2
	game.balance.player_health = 3

	if !testing.expect(t, load_ldtk_level(&game, "assets/levels/world.ldtk", STARTING_LEVEL_INDEX, -1)) {
		return
	}
	testing.expect_value(t, game.player_spawn, rl.Vector2{169, 294})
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
	testing.expect_value(t, game.player.position, rl.Vector2{160, 0})
	testing.expect_value(t, game.player.health, 2)
	testing.expect(t, game.starting_zone_found)
	testing.expect_value(t, game.level_background.texture_index, LEVEL_BACKGROUND_4B_INDEX)
	testing.expect_value(t, game.starting_teleport_phase, Starting_Teleport_Phase.FADE_IN)
	advance_starting_teleport(&game, "assets/levels/world.ldtk", STARTING_TELEPORT_FADE_DURATION)
	testing.expect_value(t, game.starting_teleport_phase, Starting_Teleport_Phase.NONE)
}

@(test)
test_background_music_follows_game_level :: proc(t: ^testing.T) {
	game := Game{
		state = .PLAYING,
		level_index = 0,
		player = Player{health = 3},
	}
	testing.expect_value(t, background_music_for_game(game), Background_Music_Track.MAZE)

	game.level_index = STARTING_LEVEL_INDEX
	testing.expect_value(
		t,
		background_music_for_game(game),
		Background_Music_Track.CAMPING,
	)

	game.level_index = BOSS_DESTINATION_LEVEL
	testing.expect_value(t, background_music_for_game(game), Background_Music_Track.BATTLE)

	game.level_index = STARTING_ZONE_LEVEL_INDEX
	testing.expect_value(t, background_music_for_game(game), Background_Music_Track.MAZE)
	game.level_index = 1
	testing.expect_value(t, background_music_for_game(game), Background_Music_Track.MAZE)
	game.state = .PAUSED
	testing.expect_value(t, background_music_for_game(game), Background_Music_Track.MAZE)

	game.level_index = -1
	testing.expect_value(t, background_music_for_game(game), Background_Music_Track.NONE)
	game.level_index = 0
	game.player.health = 0
	testing.expect_value(t, background_music_for_game(game), Background_Music_Track.NONE)
	game.player.health = 3
	game.death_fade_active = true
	testing.expect_value(t, background_music_for_game(game), Background_Music_Track.NONE)
	game.state = .TITLE
	game.level_index = 0
	testing.expect_value(t, background_music_for_game(game), Background_Music_Track.NONE)
}

@(test)
test_music_volume_is_clamped_to_zero_through_one :: proc(t: ^testing.T) {
	testing.expect_value(t, clamp_music_volume(-0.2), 0)
	testing.expect_value(t, clamp_music_volume(0.65), 0.65)
	testing.expect_value(t, clamp_music_volume(1.2), 1)
}

@(test)
test_death_restart_returns_to_starting_level :: proc(t: ^testing.T) {
	game := new_level_test_game()
	defer delete_level_test_game(&game)
	game.balance.player_health = 3
	game.balance.shotgun_starting_ammo = 24
	game.player.health = 0
	game.shotgun_ammo = 0
	game.has_key = true
	game.state = .GAME_OVER

	if !testing.expect(t, restart_game_from_start(&game, "assets/levels/world.ldtk")) {
		return
	}
	testing.expect_value(t, game.state, Game_State.PLAYING)
	testing.expect_value(t, game.level_index, STARTING_LEVEL_INDEX)
	testing.expect_value(t, game.player.position, game.player_spawn)
	testing.expect_value(t, game.player.health, 3)
	testing.expect_value(t, game.shotgun_ammo, 24)
	testing.expect(t, !game.has_key)
	testing.expect_value(t, game.game_entry_fade_timer, GAME_ENTRY_FADE_DURATION)
}

@(test)
test_death_screen_returns_to_title_menu :: proc(t: ^testing.T) {
	game := Game{state = .GAME_OVER, menu_selection = 1}
	return_to_title_menu(&game)
	testing.expect_value(t, game.state, Game_State.TITLE)
	testing.expect_value(t, game.menu_selection, 0)
}

@(test)
test_hard_difficulty_resets_player_to_one_health :: proc(t: ^testing.T) {
	game := new_level_test_game()
	defer delete_level_test_game(&game)
	game.balance.player_health = 8
	game.difficulty = .HARD

	reset_level(&game)
	testing.expect_value(t, game.player.health, 1)

	game.difficulty = .NORMAL
	reset_level(&game)
	testing.expect_value(t, game.player.health, 8)
}

@(test)
test_death_fade_completes_before_showing_screen :: proc(t: ^testing.T) {
	game := Game{state = .PLAYING}
	begin_player_death_fade(&game)

	testing.expect(t, !advance_player_death_fade(&game, DEATH_FADE_DURATION - 0.5))
	testing.expect_value(t, game.state, Game_State.PLAYING)
	testing.expect_value(t, game.death_fade_timer, DEATH_FADE_DURATION - 0.5)
	testing.expect(t, advance_player_death_fade(&game, 0.5))
	testing.expect_value(t, game.state, Game_State.GAME_OVER)
	testing.expect(t, !game.death_fade_active)
}

@(test)
test_victory_screen_waits_then_fades_in :: proc(t: ^testing.T) {
	game := Game{state = .PLAYING}
	begin_victory_sequence(&game)

	testing.expect(t, !advance_victory_sequence(&game, 2.5))
	testing.expect_value(t, game.victory_delay_timer, 2.5)
	testing.expect(t, !advance_victory_sequence(&game, 0.5))
	testing.expect(t, !game.victory_delay_active)
	testing.expect(t, game.victory_fade_active)
	testing.expect_value(t, game.victory_fade_timer, 0)
	testing.expect(t, !advance_victory_sequence(&game, 0.5))
	testing.expect_value(t, game.state, Game_State.PLAYING)
	testing.expect(t, advance_victory_sequence(&game, 0.5))
	testing.expect_value(t, game.state, Game_State.VICTORY)
	testing.expect(t, !game.victory_fade_active)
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
