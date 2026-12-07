package sho_gun

import math "core:math"
import rl "vendor:raylib"

SCREEN_SHAKE_DURATION :: 0.16
DEATH_FADE_DURATION :: 2.5
VICTORY_DELAY_DURATION :: 3.0
VICTORY_FADE_DURATION :: 1.0

// Use the configured health in normal mode and one point in hard mode.
player_max_health :: proc(game: Game) -> int {
	if game.difficulty == .HARD {
		return 1
	}
	return game.balance.player_health
}

// Start or strengthen the camera shake caused by a hit or shot.
trigger_screen_shake :: proc(game: ^Game, strength: f32) {
	game.shake_timer = SCREEN_SHAKE_DURATION
	game.shake_strength = max(game.shake_strength, strength)
}

begin_player_death_fade :: proc(game: ^Game) {
	if !game.death_fade_active {
		game.death_fade_active = true
		game.death_fade_timer = 0
	}
}

// Finish the black fade before switching to the game-over screen.
advance_player_death_fade :: proc(game: ^Game, delta_time: f32) -> bool {
	game.death_fade_timer = min(DEATH_FADE_DURATION, game.death_fade_timer + delta_time)
	if game.death_fade_timer < DEATH_FADE_DURATION {
		return false
	}
	game.death_fade_active = false
	game.state = .GAME_OVER
	return true
}

// Start the post-boss delay once, while the boss death animation can play.
begin_victory_sequence :: proc(game: ^Game) {
	if !game.victory_delay_active && !game.victory_fade_active {
		game.victory_delay_active = true
		game.victory_delay_timer = 0
	}
}

// Wait for the boss animation, fade to black, then show the victory screen.
advance_victory_sequence :: proc(game: ^Game, delta_time: f32) -> bool {
	if game.victory_delay_active {
		game.victory_delay_timer = min(
			VICTORY_DELAY_DURATION,
			game.victory_delay_timer + delta_time,
		)
		if game.victory_delay_timer < VICTORY_DELAY_DURATION {
			return false
		}
		game.victory_delay_active = false
		game.victory_fade_active = true
		game.victory_fade_timer = 0
		return false
	}
	if !game.victory_fade_active {
		return false
	}
	game.victory_fade_timer = min(
		VICTORY_FADE_DURATION,
		game.victory_fade_timer + delta_time,
	)
	if game.victory_fade_timer < VICTORY_FADE_DURATION {
		return false
	}
	game.victory_fade_active = false
	game.state = .VICTORY
	return true
}

// Clear transition state whenever a screen returns to the title menu.
return_to_title_menu :: proc(game: ^Game) {
	game.state = .TITLE
	game.menu_selection = 0
	game.settings_menu_selection = 0
	game.death_fade_active = false
	game.death_fade_timer = 0
	game.victory_delay_active = false
	game.victory_delay_timer = 0
	game.victory_fade_active = false
	game.victory_fade_timer = 0
}

// Reload the opening level and reset run-only progress for a fresh attempt.
restart_game_from_start :: proc(game: ^Game, path: string) -> bool {
	game.has_key = false
	game.key_animation_time = 0
	game.death_fade_active = false
	game.death_fade_timer = 0
	game.victory_delay_active = false
	game.victory_delay_timer = 0
	game.victory_fade_active = false
	game.victory_fade_timer = 0
	game.shotgun_ammo = game.balance.shotgun_starting_ammo
	game.boss_transition_phase = .NONE
	game.boss_transition_timer = 0
	game.starting_teleport_phase = .NONE
	game.starting_teleport_timer = 0
	if !load_ldtk_level(game, path, STARTING_LEVEL_INDEX, -1) {
		return false
	}
	reset_level(game)
	game.state = .PLAYING
	game.game_entry_fade_timer = GAME_ENTRY_FADE_DURATION
	return true
}

// Restore the player, enemies, and projectiles to their starting level state.
reset_level :: proc(game: ^Game) {
	game.player.position = game.player_spawn
	game.player.health = player_max_health(game^)
	game.death_fade_active = false
	game.death_fade_timer = 0
	game.victory_delay_active = false
	game.victory_delay_timer = 0
	game.victory_fade_active = false
	game.victory_fade_timer = 0
	game.hit_stop_timer = 0
	game.player.velocity = {}
	game.player.grounded = false
	game.player.dropping_through_platform = false
	game.player.drop_through_platform_y = 0
	game.player.damage_cooldown = 0
	game.player.hit_flash_timer = 0
	game.health_ui_shake_timer = 0
	game.health_ui_shake_strength = 0
	game.health_ui_shake_offset = {}
	game.player.animation_time = 0
	game.player.jump_start_timer = 0
	game.player.animation_row = 0
	game.player.animation_frame = 0
	game.shotgun.angle_degrees = 0
	game.weapon_mode = .SHOTGUN
	game.sword_attack_active = false
	game.sword_attack_elapsed = 0
	game.slash_effect_triggered = false
	game.slash_effect_active = false
	game.slash_effect_elapsed = 0
	game.sword_attack_cooldown = 0
	game.left_click_hold_time = 0
	game.left_click_pending = false
	game.group_slash_held = false
	game.shake_timer = 0
	game.shake_strength = 0
	game.camera_shake_offset = {}
	clear(&game.projectiles)
	clear(&game.sorcerer_orbs)
	clear(&game.impacts)
	clear(&game.enemies)
	game.boss = Boss{
		position = game.boss_spawn,
		health = FIRE_DEMON_HEALTH,
		active = game.boss_spawn_found,
		animation = .TAUNT,
	}

	for spawn_index in 0..<len(game.enemy_spawn_points) {
		spawn := game.enemy_spawn_points[spawn_index]
		speed := game.balance.knight_speed
		if spawn_index % 2 == 1 {
			speed = game.balance.knight_alternate_speed
		}
		left_bound, right_bound := enemy_patrol_bounds(game^, spawn)
		append(&game.enemies, Enemy{
			position = spawn,
			speed = speed,
			base_speed = speed,
			health = game.balance.knight_health,
			max_health = game.balance.knight_health,
			state = .PATROL,
			grounded = true,
			drop_through_platform_y = -1,
			jump_reaction_timer = -1,
			patrol_direction = 1,
			left_bound = left_bound,
			right_bound = right_bound,
		})
	}
	for spawn in game.sorcerer_spawn_points {
		append(&game.enemies, Enemy{
			position = spawn,
			health = game.balance.sorcerer_health,
			max_health = game.balance.sorcerer_health,
			is_sorcerer = true,
			state = .IDLE,
			attack_cooldown = game.balance.sorcerer_startup_delay,
			patrol_direction = 1,
			left_bound = spawn.x,
			right_bound = spawn.x,
		})
	}
	for spawn in game.gollux_spawn_points {
		append(&game.enemies, Enemy{
			position = spawn,
			speed = game.balance.gollux_speed,
			base_speed = game.balance.gollux_speed,
			health = game.balance.gollux_health,
			max_health = game.balance.gollux_health,
			is_gollux = true,
			state = .IDLE,
			patrol_direction = 1,
			left_bound = spawn.x,
			right_bound = spawn.x,
		})
	}
}

// Handle menu/game state input and call the focused gameplay update systems.
update_game :: proc(game: ^Game, delta_time: f32) {
	// Death takes priority if the player and boss are defeated in the same frame.
	if game.state == .PLAYING && game.player.health <= 0 && !game.death_fade_active {
		begin_player_death_fade(game)
		game.victory_delay_active = false
		game.victory_delay_timer = 0
		game.victory_fade_active = false
		game.victory_fade_timer = 0
		rl.PlaySound(game.death_sound)
	}
	// Freeze normal gameplay while the death fade is on screen.
	if game.death_fade_active {
		advance_player_death_fade(game, delta_time)
		return
	}
	// Start the victory sequence once the active boss has been defeated.
	if game.state == .PLAYING && game.boss.active && game.boss.health <= 0 {
		begin_victory_sequence(game)
	}
	// Let the death animation play, then freeze gameplay during the victory fade.
	if game.state == .PLAYING && (game.victory_delay_active || game.victory_fade_active) {
		if advance_victory_sequence(game, delta_time) {
			rl.PlaySound(game.victory_sound)
		}
		if game.victory_fade_active || game.state == .VICTORY {
			return
		}
	}
	// Hit-stop pauses gameplay briefly on strong impacts.
	if game.state == .PLAYING && game.hit_stop_timer > 0 {
		game.hit_stop_timer = max(0, game.hit_stop_timer - delta_time)
		return
	}
	game.health_ui_time += delta_time
	// Reduce the health UI shake over time, then clear its offset.
	if game.health_ui_shake_timer > 0 {
		game.health_ui_shake_timer = max(0, game.health_ui_shake_timer - delta_time)
		if game.health_ui_shake_timer > 0 {
			shake_magnitude := i32(max(1, int(game.health_ui_shake_strength *
				game.health_ui_shake_timer / PLAYER_HEALTH_UI_SHAKE_DURATION)))
			game.health_ui_shake_offset = rl.Vector2{
				f32(rl.GetRandomValue(-shake_magnitude, shake_magnitude)),
				f32(rl.GetRandomValue(-shake_magnitude, shake_magnitude)),
			}
		} else {
			game.health_ui_shake_strength = 0
			game.health_ui_shake_offset = {}
		}
	}

	// Debug mode prevents damage; clear an old cooldown when normal play resumes.
	if rl.IsKeyPressed(.F3) {
		game.debug_mode = !game.debug_mode
		if !game.debug_mode {
			game.player.damage_cooldown = 0
		}
	}

	// Fade the camera shake out smoothly after its timer expires.
	if game.shake_timer > 0 {
		game.shake_timer = max(0, game.shake_timer - delta_time)
		if game.shake_timer > 0 {
			shake_magnitude := i32(max(1, int(game.shake_strength * game.shake_timer / SCREEN_SHAKE_DURATION)))
			game.camera_shake_offset = rl.Vector2{
				f32(rl.GetRandomValue(-shake_magnitude, shake_magnitude)),
				f32(rl.GetRandomValue(-shake_magnitude, shake_magnitude)),
			}
		} else {
			game.shake_strength = 0
			game.camera_shake_offset = {}
		}
	}

	switch game.state {
	case .TITLE:
		// Move through the three title options and activate the selected screen.
		if rl.IsKeyPressed(.UP) || rl.IsKeyPressed(.W) {
			game.menu_selection = (game.menu_selection + 2) % 3
			play_menu_sound(game)
		} else if rl.IsKeyPressed(.DOWN) || rl.IsKeyPressed(.S) {
			game.menu_selection = (game.menu_selection + 1) % 3
			play_menu_sound(game)
		}
		if rl.IsKeyPressed(.ENTER) {
			play_menu_sound(game)
			if game.menu_selection == 0 {
				restart_game_from_start(game, LEVEL_PROJECT_PATH)
			} else if game.menu_selection == 1 {
				game.state = .TUTORIAL
			} else {
				game.state = .SETTINGS
				game.settings_menu_selection = 0
			}
		}
	case .TUTORIAL:
		if rl.IsKeyPressed(.ENTER) || rl.IsKeyPressed(.BACKSPACE) || rl.IsKeyPressed(.ESCAPE) {
			play_menu_sound(game)
			return_to_title_menu(game)
		}
	case .SETTINGS:
		// Settings has two rows: difficulty and music volume.
		if rl.IsKeyPressed(.E) || rl.IsKeyPressed(.ESCAPE) || rl.IsKeyPressed(.BACKSPACE) {
			play_menu_sound(game)
			return_to_title_menu(game)
			return
		}
		if rl.IsKeyPressed(.UP) || rl.IsKeyPressed(.W) {
			game.settings_menu_selection = (game.settings_menu_selection + 1) % 2
			play_menu_sound(game)
		} else if rl.IsKeyPressed(.DOWN) || rl.IsKeyPressed(.S) {
			game.settings_menu_selection = (game.settings_menu_selection + 1) % 2
			play_menu_sound(game)
		}
		if game.settings_menu_selection == 0 &&
		   (rl.IsKeyPressed(.LEFT) || rl.IsKeyPressed(.RIGHT) || rl.IsKeyPressed(.ENTER)) {
			play_menu_sound(game)
			if game.difficulty == .NORMAL {
				game.difficulty = .HARD
			} else {
				game.difficulty = .NORMAL
			}
		} else if game.settings_menu_selection == 1 {
			if rl.IsKeyPressed(.LEFT) {
				set_music_volume(game, game.music_volume - MUSIC_VOLUME_STEP)
				play_menu_sound(game)
			} else if rl.IsKeyPressed(.RIGHT) {
				set_music_volume(game, game.music_volume + MUSIC_VOLUME_STEP)
				play_menu_sound(game)
			}
		}
	case .GAME_OVER:
		// The death screen either returns to the title or starts a fresh run.
		if rl.IsKeyPressed(.E) {
			play_menu_sound(game)
			return_to_title_menu(game)
		} else if rl.IsKeyPressed(.SPACE) {
			play_menu_sound(game)
			restart_game_from_start(game, LEVEL_PROJECT_PATH)
		}
	case .VICTORY:
		// The victory screen uses the same return and restart controls as death.
		if rl.IsKeyPressed(.E) {
			play_menu_sound(game)
			return_to_title_menu(game)
		} else if rl.IsKeyPressed(.SPACE) {
			play_menu_sound(game)
			restart_game_from_start(game, LEVEL_PROJECT_PATH)
		}
	case .PLAYING:
		// Finish screen transitions before accepting normal movement and combat input.
		if game.boss_transition_phase != .NONE {
			advance_boss_entrance_transition(game, LEVEL_PROJECT_PATH, delta_time)
			return
		}
		if game.starting_teleport_phase != .NONE {
			advance_starting_teleport(game, LEVEL_PROJECT_PATH, delta_time)
		}
		game.game_entry_fade_timer = max(0, game.game_entry_fade_timer - delta_time)
		if game.key_available || game.has_key {
			game.key_animation_time += delta_time
		}
		// Global gameplay controls and weapon selection.
		if rl.IsKeyPressed(.R) {
			reset_level(game)
			return
		}
		if rl.IsKeyPressed(.M) || rl.IsKeyPressed(.ESCAPE) {
			play_menu_sound(game)
			game.state = .PAUSED
			return
		}
		// Do not switch weapons in the middle of a sword animation.
		if rl.IsKeyPressed(.Q) && !game.sword_attack_active {
			game.weapon_mode = .SHOTGUN if game.weapon_mode == .SWORD else .SWORD
			game.left_click_pending = false
			game.group_slash_held = false
			game.left_click_hold_time = 0
		}
		game.sword_attack_cooldown = max(0, game.sword_attack_cooldown - delta_time)
		update_sword_attack(game, delta_time)
		slash_anchor := rl.Vector2{
			game.player.position.x + f32(PLAYER_WIDTH) / 2,
			game.player.position.y + f32(PLAYER_HEIGHT) / 2,
		}
		slash_mouse_position := rl.GetScreenToWorld2D(rl.GetMousePosition(), game_camera(game^))
		if !game.sword_attack_active {
			game.player.facing_left = slash_mouse_position.x < slash_anchor.x
		}
		slash_aim_angle := math.to_degrees(
			math.atan2(slash_mouse_position.y - slash_anchor.y, slash_mouse_position.x - slash_anchor.x),
		)
		slash_aim_radians := math.to_radians(slash_aim_angle)
		slash_aim_direction := rl.Vector2{math.cos(slash_aim_radians), math.sin(slash_aim_radians)}
		handle_sword_input(game, slash_aim_direction, slash_aim_angle, delta_time)

		// Decrease the invulnerability timer and hit flash every frame.
		if game.player.damage_cooldown > 0 {
			game.player.damage_cooldown -= delta_time
			if game.player.damage_cooldown < 0 {
				game.player.damage_cooldown = 0
			}
		}
		game.player.hit_flash_timer = max(0, game.player.hit_flash_timer - delta_time)

		// Move the player before calculating weapon aim and firing.
		move_left := rl.IsKeyDown(.A) || rl.IsKeyDown(.LEFT)
		move_right := rl.IsKeyDown(.D) || rl.IsKeyDown(.RIGHT)
		update_player_movement(game, delta_time, move_left, move_right)
		damage_player_on_spikes(game)
		try_collect_key(game)
		try_collect_ammo(game)
		if try_starting_teleport(game) {
			return
		}
		if try_begin_boss_entrance_transition(game) {
			return
		}
		if try_level_portal_transition(game, LEVEL_PROJECT_PATH) {
			return
		}

		// Aim both weapons at the mouse cursor.
		shotgun_anchor := rl.Vector2{
			game.player.position.x + f32(PLAYER_WIDTH) / 2,
			game.player.position.y + f32(PLAYER_HEIGHT) / 2,
		}
		mouse_position := rl.GetScreenToWorld2D(rl.GetMousePosition(), game_camera(game^))
		if !game.sword_attack_active {
			game.player.facing_left = mouse_position.x < shotgun_anchor.x
		}
		game.shotgun.angle_degrees = math.to_degrees( // Convert the angle from radians to degrees
			math.atan2(mouse_position.y - shotgun_anchor.y, mouse_position.x - shotgun_anchor.x), 
		)
		aim_radians := math.to_radians(game.shotgun.angle_degrees)
		aim_direction := rl.Vector2{math.cos(aim_radians), math.sin(aim_radians)}

		// Select a player animation based on the active weapon and movement.
		game.player.animation_time += delta_time
		// Select the player's sprite row and frame from weapon and movement state.
		if game.weapon_mode == .SWORD {
			if game.sword_attack_active {
				if game.slash_type == .GROUP {
					game.player.animation_row = ARMED_GROUP_SLASH_ROW
					game.player.animation_frame = min(
						int(game.sword_attack_elapsed * SWORD_GROUP_FPS),
						ARMED_GROUP_FRAME_COUNT - 1,
					)
				} else {
					switch game.swing_direction {
					case .RIGHT:
						game.player.animation_row = ARMED_SWING_RIGHT_ROW
					case .LEFT:
						game.player.animation_row = ARMED_SWING_LEFT_ROW
					case .UP:
						game.player.animation_row = ARMED_SWING_UP_ROW
					case .DOWN:
						game.player.animation_row = ARMED_SWING_DOWN_ROW
					}
					game.player.animation_frame = min(
						int(game.sword_attack_elapsed * SWORD_SWING_FPS),
						ARMED_SWING_FRAME_COUNT - 1,
					)
				}
			} else if move_left || move_right || math.abs(game.player.velocity.x) > PLAYER_RUN_SPEED_THRESHOLD {
				game.player.animation_row = ARMED_WALK_ROW
				game.player.animation_frame =
					int(game.player.animation_time * PLAYER_ANIMATION_FPS) % ARMED_WALK_FRAME_COUNT
			} else {
				game.player.animation_row = ARMED_IDLE_ROW
				game.player.animation_frame =
					int(game.player.animation_time * PLAYER_ANIMATION_FPS) % ARMED_IDLE_FRAME_COUNT
			}
		} else if !game.player.grounded {
			if game.player.jump_start_timer > 0 {
				game.player.animation_row = 2
				game.player.animation_frame = 0
			} else if game.player.velocity.y < -80 {
				game.player.animation_row = 2
				game.player.animation_frame = 1
			} else if game.player.velocity.y < 80 {
				game.player.animation_row = 2
				game.player.animation_frame = 2
			} else {
				game.player.animation_row = 3
				game.player.animation_frame = int(game.player.animation_time * PLAYER_ANIMATION_FPS) % 2
			}
		} else if math.abs(game.player.velocity.x) > PLAYER_RUN_SPEED_THRESHOLD {
			game.player.animation_row = 1
			game.player.animation_frame = int(game.player.animation_time * PLAYER_ANIMATION_FPS) % 6
		} else if move_left || move_right {
			game.player.animation_row = 0
			game.player.animation_frame = int(game.player.animation_time * PLAYER_ANIMATION_FPS) % 6
		} else {
			game.player.animation_row = 0
			game.player.animation_frame = 0
		}

		fire_shotgun(game, shotgun_anchor, mouse_position)

		// Update enemies, then resolve projectile movement and hits.
		update_enemies(game, delta_time)
		update_boss(game, delta_time)
		update_projectiles(game, delta_time)
		update_sorcerer_orbs(game, delta_time)

	case .PAUSED:
		// Resume, restart the current level, or return to the title screen.
		if rl.IsKeyPressed(.E) {
			play_menu_sound(game)
			return_to_title_menu(game)
			return
		}
		if rl.IsKeyPressed(.R) {
			play_menu_sound(game)
			reset_level(game)
			game.state = .PLAYING
			return
		}
		if rl.IsKeyPressed(.M) || rl.IsKeyPressed(.ENTER) || rl.IsKeyPressed(.ESCAPE) {
			play_menu_sound(game)
			game.state = .PLAYING
			return
		}
	}
}
