package sho_gun

import "core:testing"
import rl "vendor:raylib"

@(test)
test_shotgun_spends_one_shell_per_burst :: proc(t: ^testing.T) {
	game := Game{
		weapon_mode = .SHOTGUN,
		shotgun_ammo = 2,
		balance = Balance_Settings{
			shotgun_pellet_count = 6,
			shotgun_projectile_speed = 700,
			shotgun_recoil_speed = 420,
			shotgun_spread_degrees = 18,
		},
		projectiles = make([dynamic]Projectile),
	}
	defer delete(game.projectiles)

	testing.expect(t, fire_shotgun_burst(&game, rl.Vector2{}, rl.Vector2{10, 0}))
	testing.expect_value(t, game.shotgun_ammo, 1)
	testing.expect_value(t, len(game.projectiles), 6)

	game.shotgun_ammo = 0
	testing.expect(t, !fire_shotgun_burst(&game, rl.Vector2{}, rl.Vector2{10, 0}))
	testing.expect_value(t, game.shotgun_ammo, 0)
	testing.expect_value(t, len(game.projectiles), 6)
}

@(test)
test_shotgun_does_not_spend_shell_for_invalid_aim :: proc(t: ^testing.T) {
	game := Game{
		weapon_mode = .SHOTGUN,
		shotgun_ammo = 1,
		projectiles = make([dynamic]Projectile),
	}
	defer delete(game.projectiles)

	testing.expect(t, !fire_shotgun_burst(&game, rl.Vector2{5, 5}, rl.Vector2{5, 5}))
	testing.expect_value(t, game.shotgun_ammo, 1)
	testing.expect_value(t, len(game.projectiles), 0)
}

@(test)
test_sorcerer_orbs_pass_platforms_but_stop_at_walls :: proc(t: ^testing.T) {
	game := Game{
		player = Player{position = rl.Vector2{900, 450}},
		level_size = rl.Vector2{960, 540},
		platforms = make([dynamic]Platform),
		walls = make([dynamic]Solid_Wall),
		sorcerer_orbs = make([dynamic]Sorcerer_Orb),
	}
	defer delete(game.platforms)
	defer delete(game.walls)
	defer delete(game.sorcerer_orbs)

	append(&game.platforms, Platform{
		position = rl.Vector2{42, 76},
		size = rl.Vector2{20, 16},
	})
	append(&game.walls, Solid_Wall{
		position = rl.Vector2{65, 70},
		size = rl.Vector2{10, 20},
	})
	append(&game.sorcerer_orbs, Sorcerer_Orb{
		position = rl.Vector2{40, 80},
		velocity = rl.Vector2{100, 0},
		speed = 100,
		radius = 2,
		lifetime = 5,
	})

	update_sorcerer_orbs(&game, 0.2)
	testing.expect_value(t, len(game.sorcerer_orbs), 1)
	testing.expect_value(t, game.sorcerer_orbs[0].position.x, 60)

	update_sorcerer_orbs(&game, 0.2)
	testing.expect_value(t, len(game.sorcerer_orbs), 0)
}

@(test)
test_shotgun_projectiles_pass_platforms_but_stop_at_walls :: proc(t: ^testing.T) {
	game := Game{
		player = Player{position = rl.Vector2{900, 450}},
		level_size = rl.Vector2{960, 540},
		platforms = make([dynamic]Platform),
		walls = make([dynamic]Solid_Wall),
		projectiles = make([dynamic]Projectile),
		impacts = make([dynamic]Impact_Effect),
	}
	defer delete(game.platforms)
	defer delete(game.walls)
	defer delete(game.projectiles)
	defer delete(game.impacts)

	append(&game.platforms, Platform{
		position = rl.Vector2{42, 76},
		size = rl.Vector2{20, 16},
	})
	append(&game.walls, Solid_Wall{
		position = rl.Vector2{65, 70},
		size = rl.Vector2{10, 20},
	})
	append(&game.projectiles, Projectile{
		position = rl.Vector2{40, 80},
		velocity = rl.Vector2{100, 0},
		radius = 2,
	})

	update_projectiles(&game, 0.2)
	testing.expect_value(t, len(game.projectiles), 1)
	testing.expect_value(t, game.projectiles[0].position.x, 60)

	update_projectiles(&game, 0.2)
	testing.expect_value(t, len(game.projectiles), 0)
}

@(test)
test_shotgun_projectiles_use_active_level_bounds :: proc(t: ^testing.T) {
	game := Game{
		player = Player{position = rl.Vector2{1200, 800}},
		level_size = rl.Vector2{1472, 1040},
		walls = make([dynamic]Solid_Wall),
		projectiles = make([dynamic]Projectile),
		impacts = make([dynamic]Impact_Effect),
	}
	defer delete(game.walls)
	defer delete(game.projectiles)
	defer delete(game.impacts)

	append(&game.projectiles, Projectile{
		position = rl.Vector2{950, 600},
		velocity = rl.Vector2{100, 0},
		radius = 2,
	})
	update_projectiles(&game, 0.2)
	testing.expect_value(t, len(game.projectiles), 1)
	testing.expect_value(t, game.projectiles[0].position.x, 970)

	game.projectiles[0].position = rl.Vector2{1460, 600}
	update_projectiles(&game, 0.2)
	testing.expect_value(t, len(game.projectiles), 0)
}

@(test)
test_spikes_damage_player_once_per_cooldown :: proc(t: ^testing.T) {
	game := Game{
		player = Player{position = rl.Vector2{0, 10}, health = 3},
		spikes = make([dynamic]Spike_Hazard),
	}
	defer delete(game.spikes)
	append(&game.spikes, Spike_Hazard{
		position = rl.Vector2{30, 10},
		size = rl.Vector2{16, 16},
	})

	damage_player_on_spikes(&game)
	testing.expect_value(t, game.player.health, 3)

	game.player.position.x = 20
	damage_player_on_spikes(&game)
	testing.expect_value(t, game.player.health, 2)
	testing.expect_value(t, game.player.damage_cooldown, 0.6)
	testing.expect_value(t, game.player.hit_flash_timer, PLAYER_HIT_FLASH_DURATION)
	testing.expect_value(t, game.player.velocity.x, -PLAYER_KNOCKBACK_SPEED)
	testing.expect_value(t, game.player.velocity.y, -PLAYER_KNOCKBACK_LIFT)

	damage_player_on_spikes(&game)
	testing.expect_value(t, game.player.health, 2)
}

@(test)
test_spikes_damage_player_when_landing_on_them :: proc(t: ^testing.T) {
	game := Game{
		player = Player{position = rl.Vector2{0, 58}, health = 3},
		spikes = make([dynamic]Spike_Hazard),
	}
	defer delete(game.spikes)
	append(&game.spikes, Spike_Hazard{
		position = rl.Vector2{0, 100},
		size = rl.Vector2{30, 16},
	})

	damage_player_on_spikes(&game)
	testing.expect_value(t, game.player.health, 2)
	testing.expect_value(t, game.player.damage_cooldown, 0.6)
}

@(test)
test_player_damage_starts_health_ui_shake :: proc(t: ^testing.T) {
	game := Game{
		player = Player{position = rl.Vector2{10, 10}, health = 3},
	}

	damage_player(&game, 1, rl.Vector2{60, 20})
	testing.expect_value(t, game.player.health, 2)
	testing.expect_value(t, game.health_ui_shake_timer, PLAYER_HEALTH_UI_SHAKE_DURATION)
	testing.expect_value(t, game.player.hit_flash_timer, PLAYER_HIT_FLASH_DURATION)
	testing.expect_value(t, game.player.velocity.x, -PLAYER_KNOCKBACK_SPEED)
	testing.expect_value(t, game.player.velocity.y, -PLAYER_KNOCKBACK_LIFT)

	damage_player(&game, 0, rl.Vector2{})
	testing.expect_value(t, game.player.health, 2)
}

@(test)
test_debug_mode_prevents_damage_until_disabled :: proc(t: ^testing.T) {
	game := Game{
		player = Player{position = rl.Vector2{10, 10}, health = 3},
		debug_mode = true,
		spikes = make([dynamic]Spike_Hazard),
	}
	defer delete(game.spikes)
	append(&game.spikes, Spike_Hazard{
		position = rl.Vector2{10, 10},
		size = rl.Vector2{16, 16},
	})

	damage_player(&game, 1, rl.Vector2{60, 20})
	testing.expect_value(t, game.player.health, 3)
	testing.expect_value(t, game.player.velocity, rl.Vector2{})
	testing.expect_value(t, game.player.hit_flash_timer, 0)
	damage_player_on_spikes(&game)
	testing.expect_value(t, game.player.health, 3)
	testing.expect_value(t, game.player.damage_cooldown, 0)

	game.debug_mode = false
	damage_player(&game, 1, rl.Vector2{60, 20})
	testing.expect_value(t, game.player.health, 2)
}

@(test)
test_player_health_icon_uses_health_state_frame :: proc(t: ^testing.T) {
	testing.expect_value(t, player_health_icon_frame(3), 0)
	testing.expect_value(t, player_health_icon_frame(2), 1)
	testing.expect_value(t, player_health_icon_frame(1), 2)
	testing.expect_value(t, player_health_icon_frame(0), 3)
}

@(test)
test_player_drops_through_the_platform_they_stand_on :: proc(t: ^testing.T) {
	platform := Platform{
		position = rl.Vector2{0, 100},
		size = rl.Vector2{100, 16},
	}
	game := Game{
		player = Player{
			position = rl.Vector2{20, 58},
			grounded = true,
		},
		platforms = make([dynamic]Platform),
	}
	defer delete(game.platforms)
	append(&game.platforms, platform)

	testing.expect(t, start_player_drop_through_platform(&game))
	testing.expect(t, !game.player.grounded)
	testing.expect(t, game.player.dropping_through_platform)
	testing.expect(t, player_ignores_platform(game.player, platform))

	game.player.position.y = 101
	update_player_platform_drop(&game.player)
	testing.expect(t, !game.player.dropping_through_platform)
	testing.expect(t, !player_ignores_platform(game.player, platform))
}
