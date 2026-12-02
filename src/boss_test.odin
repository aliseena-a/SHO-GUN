package sho_gun

import "core:testing"
import rl "vendor:raylib"

@(test)
test_boss_animations_follow_authored_frame_durations :: proc(t: ^testing.T) {
	testing.expect_value(t, boss_animation_frame(.IDLE, 0.159), 0)
	testing.expect_value(t, boss_animation_frame(.IDLE, 0.160), 1)
	testing.expect_value(t, boss_animation_frame(.DEATH, 3.3), 25)
	testing.expect(t, boss_animation_duration(.IDLE) > 1.479)
	testing.expect(t, boss_animation_duration(.IDLE) < 1.481)
	testing.expect(t, boss_animation_duration(.WALK) > 1.099)
	testing.expect(t, boss_animation_duration(.WALK) < 1.101)
	testing.expect(t, boss_animation_duration(.IDLE_TO_RUN) > 0.419)
	testing.expect(t, boss_animation_duration(.IDLE_TO_RUN) < 0.421)
	testing.expect(t, boss_animation_duration(.RUN) > 0.719)
	testing.expect(t, boss_animation_duration(.RUN) < 0.721)
	testing.expect(t, boss_animation_duration(.RUN_TO_IDLE) > 0.559)
	testing.expect(t, boss_animation_duration(.RUN_TO_IDLE) < 0.561)
	testing.expect(t, boss_animation_duration(.ATTACK) > 1.589)
	testing.expect(t, boss_animation_duration(.ATTACK) < 1.591)
	testing.expect(t, boss_animation_duration(.ATTACK2) > 1.259)
	testing.expect(t, boss_animation_duration(.ATTACK2) < 1.261)
	testing.expect(t, boss_animation_duration(.TAUNT) > 2.109)
	testing.expect(t, boss_animation_duration(.TAUNT) < 2.111)
	testing.expect(t, boss_animation_duration(.HURT) > 0.619)
	testing.expect(t, boss_animation_duration(.HURT) < 0.621)
	testing.expect(t, boss_animation_duration(.DEATH) > 3.399)
	testing.expect(t, boss_animation_duration(.DEATH) < 3.401)
}

@(test)
test_boss_attack_hitboxes_use_feet_pivot_and_flip :: proc(t: ^testing.T) {
	feet := rl.Vector2{100, 100}
	right_box := boss_hitbox(.ATTACK, 6, false, feet)
	left_box := boss_hitbox(.ATTACK, 6, true, feet)

	testing.expect(t, right_box.x > 137.49 && right_box.x < 137.51)
	testing.expect(t, right_box.y > -27.51 && right_box.y < -27.49)
	testing.expect(t, right_box.width > 68.99 && right_box.width < 69.01)
	testing.expect(t, right_box.height > 116.99 && right_box.height < 117.01)
	testing.expect(t, left_box.x > -6.51 && left_box.x < -6.49)
	testing.expect_value(t, boss_hitbox(.ATTACK, 5, false, feet).width, 0)
}

@(test)
test_boss_takes_one_damage_and_enters_hurt_or_death :: proc(t: ^testing.T) {
	boss := Boss{active = true, health = FIRE_DEMON_HEALTH}
	damage_boss(&boss, FIRE_DEMON_SWORD_DAMAGE, 1)
	testing.expect_value(t, boss.health, FIRE_DEMON_HEALTH - FIRE_DEMON_SWORD_DAMAGE)
	testing.expect_value(t, boss.animation, Boss_Animation.HURT)
	testing.expect_value(t, boss.knockback_velocity, FIRE_DEMON_KNOCKBACK_SPEED)

	damage_boss(&boss, FIRE_DEMON_HEALTH - FIRE_DEMON_SWORD_DAMAGE, 0)
	testing.expect_value(t, boss.health, 0)
	testing.expect_value(t, boss.animation, Boss_Animation.DEATH)
}

@(test)
test_boss_health_ui_only_shows_for_living_level_five_boss :: proc(t: ^testing.T) {
	game := Game{
		state = .PLAYING,
		level_index = BOSS_DESTINATION_LEVEL,
		boss = Boss{active = true, health = FIRE_DEMON_HEALTH},
	}
	testing.expect(t, boss_health_ui_visible(game))

	game.boss.health = 0
	testing.expect(t, !boss_health_ui_visible(game))
	game.boss.health = FIRE_DEMON_HEALTH
	game.level_index = 0
	testing.expect(t, !boss_health_ui_visible(game))
}

@(test)
test_boss_gravity_lands_on_platform :: proc(t: ^testing.T) {
	game := Game{
		player = Player{position = rl.Vector2{350, 0}},
		level_size = rl.Vector2{400, 300},
		boss = Boss{
			position = rl.Vector2{200, 100},
			health = FIRE_DEMON_HEALTH,
			active = true,
			animation = .IDLE,
		},
		platforms = make([dynamic]Platform),
	}
	defer delete(game.platforms)
	append(&game.platforms, Platform{position = rl.Vector2{0, 150}, size = rl.Vector2{400, 16}})

	update_boss(&game, 0.5)
	testing.expect_value(t, game.boss.position.y, 150)
	testing.expect_value(t, game.boss.velocity_y, 0)
	testing.expect(t, game.boss.grounded)
}

@(test)
test_boss_knockback_moves_boss_slightly_when_hurt :: proc(t: ^testing.T) {
	game := Game{
		player = Player{position = rl.Vector2{350, 0}},
		level_size = rl.Vector2{400, 300},
		boss = Boss{
			position = rl.Vector2{200, 100},
			health = FIRE_DEMON_HEALTH,
			active = true,
			animation = .IDLE,
		},
		platforms = make([dynamic]Platform),
	}
	defer delete(game.platforms)
	append(&game.platforms, Platform{position = rl.Vector2{0, 100}, size = rl.Vector2{400, 16}})
	damage_boss(&game.boss, FIRE_DEMON_SWORD_DAMAGE, -1)

	update_boss(&game, 0.1)
	testing.expect(t, game.boss.position.x < 195)
	testing.expect(t, game.boss.position.x > 193)
}

@(test)
test_both_weapons_damage_the_boss_once_per_hit :: proc(t: ^testing.T) {
	projectile_game := Game{
		level_size = rl.Vector2{960, 540},
		boss = Boss{position = rl.Vector2{100, 100}, health = FIRE_DEMON_HEALTH, active = true},
		projectiles = make([dynamic]Projectile),
	}
	defer delete(projectile_game.projectiles)
	append(&projectile_game.projectiles, Projectile{position = rl.Vector2{100, 80}, radius = 2})

	update_projectiles(&projectile_game, 0)
	testing.expect_value(
		t,
		projectile_game.boss.health,
		FIRE_DEMON_HEALTH - FIRE_DEMON_SHOTGUN_DAMAGE,
	)
	testing.expect_value(t, len(projectile_game.projectiles), 0)

	sword_game := Game{
		player = Player{position = rl.Vector2{0, 58}},
		balance = Balance_Settings{sword_light_range = 72},
		sword_attack_aim_direction = rl.Vector2{1, 0},
		boss = Boss{position = rl.Vector2{100, 100}, health = FIRE_DEMON_HEALTH, active = true},
	}
	damage_enemies_with_sword(&sword_game)
	testing.expect_value(t, sword_game.boss.health, FIRE_DEMON_HEALTH - FIRE_DEMON_SWORD_DAMAGE)
}

@(test)
test_boss_uses_guide_walk_and_run_speeds :: proc(t: ^testing.T) {
	walking := Game{
		player = Player{position = rl.Vector2{225, 358}},
		level_size = rl.Vector2{960, 540},
		boss = Boss{
			position = rl.Vector2{100, 400},
			health = FIRE_DEMON_HEALTH,
			active = true,
			animation = .IDLE,
		},
	}
	update_boss(&walking, 0.1)
	testing.expect_value(t, walking.boss.animation, Boss_Animation.WALK)
	testing.expect(t, walking.boss.position.x > 107.39 && walking.boss.position.x < 107.41)

	running := Game{
		player = Player{position = rl.Vector2{400, 358}},
		level_size = rl.Vector2{960, 540},
		boss = Boss{
			position = rl.Vector2{100, 400},
			health = FIRE_DEMON_HEALTH,
			active = true,
			animation = .IDLE,
		},
	}
	update_boss(&running, 0.01)
	update_boss(&running, 0.43)
	update_boss(&running, 0.1)
	testing.expect_value(t, running.boss.animation, Boss_Animation.RUN)
	testing.expect(t, running.boss.position.x > 119.29 && running.boss.position.x < 119.31)
}

@(test)
test_boss_attack_damages_player_only_once_in_active_window :: proc(t: ^testing.T) {
	game := Game{
		player = Player{position = rl.Vector2{130, 58}, health = 5},
		boss = Boss{
			position = rl.Vector2{100, 100},
			health = FIRE_DEMON_HEALTH,
			active = true,
			animation = .ATTACK,
		},
	}

	update_boss(&game, 0.64)
	testing.expect_value(t, game.player.health, 4)
	testing.expect(t, game.boss.attack_hit_applied)

	update_boss(&game, 0.1)
	testing.expect_value(t, game.player.health, 4)
	testing.expect(t, game.shake_strength > 2.49 && game.shake_strength < 2.51)
	testing.expect(t, game.hit_stop_timer > 0.059 && game.hit_stop_timer < 0.061)
}

@(test)
test_boss_attack2_hits_on_its_fourth_frame :: proc(t: ^testing.T) {
	game := Game{
		player = Player{position = rl.Vector2{130, 58}, health = 5},
		boss = Boss{
			position = rl.Vector2{100, 100},
			health = FIRE_DEMON_HEALTH,
			active = true,
			animation = .ATTACK2,
		},
	}

	update_boss(&game, 0.22)
	testing.expect_value(t, game.player.health, 4)
	testing.expect(t, game.boss.attack_hit_applied)
}

@(test)
test_boss_lunges_during_active_attack_frames :: proc(t: ^testing.T) {
	game := Game{
		player = Player{position = rl.Vector2{300, 58}, health = 5},
		boss = Boss{
			position = rl.Vector2{100, 100},
			health = FIRE_DEMON_HEALTH,
			active = true,
			animation = .ATTACK,
		},
	}

	update_boss(&game, boss_frame_start(.ATTACK, 6))
	update_boss(&game, boss_frame_start(.ATTACK, 9) - boss_frame_start(.ATTACK, 6))
	testing.expect(t, game.boss.position.x > 143.9 && game.boss.position.x < 144.1)
}

@(test)
test_boss_chains_attack2_during_first_attack_cancel_window :: proc(t: ^testing.T) {
	game := Game{
		player = Player{position = rl.Vector2{170, 58}, health = 5},
		boss = Boss{
			position = rl.Vector2{100, 100},
			health = FIRE_DEMON_HEALTH,
			active = true,
			animation = .ATTACK,
			animation_elapsed = FIRE_DEMON_ATTACK_COMBO_TIME,
			attack_cancel_checked = true,
		},
	}

	update_boss(&game, 0.01)
	testing.expect_value(t, game.boss.animation, Boss_Animation.ATTACK2)
	testing.expect_value(t, game.boss.animation_elapsed, 0)
}

@(test)
test_boss_repeats_attack_combo_when_player_stays_close :: proc(t: ^testing.T) {
	game := Game{
		player = Player{position = rl.Vector2{170, 58}, health = 5},
		boss = Boss{
			position = rl.Vector2{100, 100},
			health = FIRE_DEMON_HEALTH,
			active = true,
			animation = .ATTACK2,
			animation_elapsed = FIRE_DEMON_ATTACK2_CANCEL_START - 0.01,
		},
	}

	update_boss(&game, 0.01)
	testing.expect_value(t, game.boss.animation, Boss_Animation.ATTACK)
	testing.expect_value(t, game.boss.animation_elapsed, 0)
}
