package sho_gun

import rl "vendor:raylib"

PLAYER_WIDTH :: 30
PLAYER_HEIGHT :: 42	
PLAYER_SPRITE_FRAME_WIDTH :: 30
PLAYER_SPRITE_FRAME_HEIGHT :: 42
ARMED_FRAME_WIDTH :: 64
ARMED_FRAME_HEIGHT :: 69
ARMED_ORIGIN_X :: 21
ARMED_ORIGIN_Y :: 12
ARMED_IDLE_ROW :: 0
ARMED_WALK_ROW :: 1
ARMED_SWING_RIGHT_ROW :: 2
ARMED_SWING_LEFT_ROW :: 3
ARMED_SWING_UP_ROW :: 4
ARMED_SWING_DOWN_ROW :: 5
ARMED_GROUP_SLASH_ROW :: 6
ARMED_SWING_FRAME_COUNT :: 8
ARMED_GROUP_FRAME_COUNT :: 20
ARMED_IDLE_FRAME_COUNT :: 4
ARMED_WALK_FRAME_COUNT :: 6
PLAYER_ANIMATION_FPS :: 10.0
PLAYER_RUN_SPEED_THRESHOLD :: 90.0
GRAVITY :: 1200.0
JUMP_SPEED :: 520.0
RECOIL_HORIZONTAL_DAMPING :: 5.0
PLAYER_HIT_FLASH_DURATION :: 0.24
PLAYER_KNOCKBACK_SPEED :: 160.0
PLAYER_KNOCKBACK_LIFT :: 150.0
PLAYER_HEALTH_UI_SHAKE_DURATION :: 0.28

player_health_icon_frame :: proc(health: int) -> int {
	return min(3, max(0, 3 - health))
}

// Apply health loss and the shared flash, knockback, and UI feedback.
damage_player :: proc(game: ^Game, damage: int, source_position: rl.Vector2) {
	// Debug mode, invalid damage, and an already defeated player block damage.
	if game.debug_mode || damage <= 0 || game.player.health <= 0 {
		return
	}
	rl.PlaySound(game.player_hit_sound)
	game.player.health = max(0, game.player.health - damage)
	game.player.hit_flash_timer = PLAYER_HIT_FLASH_DURATION
	player_center_x := game.player.position.x + f32(PLAYER_WIDTH) / 2
	knockback_direction := f32(1)
	// Push the player away from the hit source; facing breaks a perfectly centered tie.
	if player_center_x > source_position.x {
		knockback_direction = 1
	} else if player_center_x < source_position.x {
		knockback_direction = -1
	} else if game.player.facing_left {
		knockback_direction = 1
	} else {
		knockback_direction = -1
	}
	game.player.velocity.x = knockback_direction * PLAYER_KNOCKBACK_SPEED
	game.player.velocity.y = min(game.player.velocity.y, -PLAYER_KNOCKBACK_LIFT)
	game.player.grounded = false
	game.health_ui_shake_timer = PLAYER_HEALTH_UI_SHAKE_DURATION
	game.health_ui_shake_strength = 5
}

// Damage the player once per invulnerability window while touching spikes.
damage_player_on_spikes :: proc(game: ^Game) {
	// Spikes share the player's debug protection and invulnerability cooldown.
	if game.debug_mode || game.player.damage_cooldown > 0 {
		return
	}
	player_rect := rl.Rectangle{
		game.player.position.x,
		game.player.position.y,
		f32(PLAYER_WIDTH),
		f32(PLAYER_HEIGHT) + 1,
	}
	for spike in game.spikes {
		spike_rect := rl.Rectangle{
			spike.position.x,
			spike.position.y,
			spike.size.x,
			spike.size.y,
		}
		if rl.CheckCollisionRecs(player_rect, spike_rect) {
			damage_player(
				game,
				1,
				rl.Vector2{
					spike.position.x + spike.size.x / 2,
					spike.position.y + spike.size.y / 2,
				},
			)
			game.player.damage_cooldown = 0.6
			trigger_screen_shake(game, 4)
			return
		}
	}
}

// Begin dropping only when the player is standing on a platform.
start_player_drop_through_platform :: proc(game: ^Game) -> bool {
	if !game.player.grounded {
		return false
	}

	player_bottom := game.player.position.y + f32(PLAYER_HEIGHT)
	// Only drop through a platform that the player's feet currently touch.
	for platform in game.platforms {
		overlaps_horizontally :=
			game.player.position.x + f32(PLAYER_WIDTH) > platform.position.x &&
			game.player.position.x < platform.position.x + platform.size.x
		is_standing_on_platform := abs(player_bottom - platform.position.y) <= 1.5
		if overlaps_horizontally && is_standing_on_platform {
			game.player.dropping_through_platform = true
			game.player.drop_through_platform_y = platform.position.y
			game.player.grounded = false
			return true
		}
	}
	return false
}

player_ignores_platform :: proc(player: Player, platform: Platform) -> bool {
	return player.dropping_through_platform &&
		player.drop_through_platform_y == platform.position.y
}

update_player_platform_drop :: proc(player: ^Player) {
	// Stop ignoring the platform once the player has passed below it.
	if player.dropping_through_platform &&
	   player.position.y > player.drop_through_platform_y {
		player.dropping_through_platform = false
	}
}

// Keep horizontal movement from pushing the player through Gollux.
resolve_player_gollux_horizontal_collisions :: proc(game: ^Game, horizontal_delta: f32) {
	for enemy in game.enemies {
		if !enemy.is_gollux || enemy.state == .DEAD {
			continue
		}
		size := enemy_size(enemy)
		overlaps_y :=
			game.player.position.y + f32(PLAYER_HEIGHT) > enemy.position.y &&
			game.player.position.y < enemy.position.y + size.y
		overlaps_x :=
			game.player.position.x + f32(PLAYER_WIDTH) > enemy.position.x &&
			game.player.position.x < enemy.position.x + size.x
		if overlaps_x && overlaps_y {
			if horizontal_delta > 0 {
				game.player.position.x = enemy.position.x - f32(PLAYER_WIDTH)
				game.player.velocity.x = 0
			} else if horizontal_delta < 0 {
				game.player.position.x = enemy.position.x + size.x
				game.player.velocity.x = 0
			}
		}
	}
}

// Keep the player from walking through the boss while it is alive.
resolve_player_boss_horizontal_collision :: proc(game: ^Game, horizontal_delta: f32) {
	if !game.boss.active || game.boss.health <= 0 {
		return
	}
	boss_box := boss_hurtbox(game.boss)
	overlaps_y :=
		game.player.position.y + f32(PLAYER_HEIGHT) > boss_box.y &&
		game.player.position.y < boss_box.y + boss_box.height
	overlaps_x :=
		game.player.position.x + f32(PLAYER_WIDTH) > boss_box.x &&
		game.player.position.x < boss_box.x + boss_box.width
	if overlaps_x && overlaps_y {
		if horizontal_delta > 0 {
			game.player.position.x = boss_box.x - f32(PLAYER_WIDTH)
			game.player.velocity.x = 0
		} else if horizontal_delta < 0 {
			game.player.position.x = boss_box.x + boss_box.width
			game.player.velocity.x = 0
		}
	}
}

// Apply player input, recoil, gravity, platform landing, and screen limits.
update_player_movement :: proc(game: ^Game, delta_time: f32, move_left, move_right: bool) {
	// Combine keyboard motion with the shotgun recoil's horizontal velocity.
	horizontal_delta := f32(0)
	if move_left {
		horizontal_delta -= game.player.speed * delta_time
	}
	if move_right {
		horizontal_delta += game.player.speed * delta_time
	}

	// Apply and gradually damp horizontal recoil while sword attacks animate.
	horizontal_delta += game.player.velocity.x * delta_time
	game.player.position.x += horizontal_delta
	game.player.velocity.x *= max(0, 1 - RECOIL_HORIZONTAL_DAMPING * delta_time)

	// Walls block horizontal movement; platforms remain one-way surfaces.
	for wall in game.walls {
		player_right := game.player.position.x + f32(PLAYER_WIDTH)
		player_bottom := game.player.position.y + f32(PLAYER_HEIGHT)
		overlaps_wall :=
			player_right > wall.position.x &&
			game.player.position.x < wall.position.x + wall.size.x &&
			player_bottom > wall.position.y &&
			game.player.position.y < wall.position.y + wall.size.y
		if overlaps_wall {
			if horizontal_delta > 0 {
				game.player.position.x = wall.position.x - f32(PLAYER_WIDTH)
				game.player.velocity.x = 0
			} else if horizontal_delta < 0 {
				game.player.position.x = wall.position.x + wall.size.x
				game.player.velocity.x = 0
			}
		}
	}
	resolve_player_gollux_horizontal_collisions(game, horizontal_delta)
	resolve_player_boss_horizontal_collision(game, horizontal_delta)

	// Down starts a platform drop; jump is only accepted while grounded.
	if rl.IsKeyPressed(.S) || rl.IsKeyPressed(.DOWN) {
		start_player_drop_through_platform(game)
	}
	if game.player.grounded && (rl.IsKeyPressed(.SPACE) || rl.IsKeyPressed(.W) || rl.IsKeyPressed(.UP)) {
		game.player.velocity.y = -JUMP_SPEED
		game.player.grounded = false
		game.player.jump_start_timer = 0.12
	}
	if game.player.jump_start_timer > 0 {
		game.player.jump_start_timer = max(0, game.player.jump_start_timer - delta_time)
	}

	// Apply gravity and update the player's vertical position.
	previous_y := game.player.position.y
	game.player.velocity.y += GRAVITY * delta_time
	game.player.position.y += game.player.velocity.y * delta_time
	game.player.grounded = false

	// Solid walls stop vertical movement from either direction.
	for wall in game.walls {
		player_right := game.player.position.x + f32(PLAYER_WIDTH)
		player_bottom := game.player.position.y + f32(PLAYER_HEIGHT)
		previous_bottom := previous_y + f32(PLAYER_HEIGHT)
		overlaps_wall_x :=
			player_right > wall.position.x &&
			game.player.position.x < wall.position.x + wall.size.x
		if overlaps_wall_x && game.player.velocity.y > 0 &&
		   previous_bottom <= wall.position.y && player_bottom >= wall.position.y {
			game.player.position.y = wall.position.y - f32(PLAYER_HEIGHT)
			game.player.velocity.y = 0
			game.player.grounded = true
		} else if overlaps_wall_x && game.player.velocity.y < 0 &&
		          previous_y >= wall.position.y + wall.size.y &&
		          game.player.position.y <= wall.position.y + wall.size.y {
			game.player.position.y = wall.position.y + wall.size.y
			game.player.velocity.y = 0
		}
	}

	// Gollux can be stood on, so resolve its vertical collision separately.
	for enemy in game.enemies {
		if !enemy.is_gollux || enemy.state == .DEAD {
			continue
		}
		size := enemy_size(enemy)
		player_right := game.player.position.x + f32(PLAYER_WIDTH)
		enemy_right := enemy.position.x + size.x
		overlaps_x := player_right > enemy.position.x && game.player.position.x < enemy_right
		player_bottom := game.player.position.y + f32(PLAYER_HEIGHT)
		previous_bottom := previous_y + f32(PLAYER_HEIGHT)
		if overlaps_x && game.player.velocity.y >= 0 &&
		   previous_bottom <= enemy.position.y && player_bottom >= enemy.position.y {
			game.player.position.y = enemy.position.y - f32(PLAYER_HEIGHT)
			game.player.velocity.y = 0
			game.player.grounded = true
		} else if overlaps_x && game.player.velocity.y < 0 &&
		          previous_y >= enemy.position.y + size.y &&
		          game.player.position.y <= enemy.position.y + size.y {
			game.player.position.y = enemy.position.y + size.y
			game.player.velocity.y = 0
		}
	}

	// Land on platforms when falling through their top surface.
	for platform in game.platforms {
		player_bottom := game.player.position.y + f32(PLAYER_HEIGHT) 
		previous_bottom := previous_y + f32(PLAYER_HEIGHT)
		overlaps_horizontally :=
			game.player.position.x + f32(PLAYER_WIDTH) > platform.position.x &&
			game.player.position.x < platform.position.x + platform.size.x
		if !player_ignores_platform(game.player, platform) &&
		   overlaps_horizontally &&
		   game.player.velocity.y >= 0 &&
		   previous_bottom <= platform.position.y &&
		   player_bottom >= platform.position.y {
			game.player.position.y = platform.position.y - f32(PLAYER_HEIGHT)
			game.player.velocity.y = 0
			game.player.grounded = true
		}
	}
	update_player_platform_drop(&game.player)

	// Keep player within window bounds
	if game.player.position.x < 0 {
		game.player.position.x = 0
		if game.player.velocity.x < 0 {
			game.player.velocity.x = 0
		}
	}
	max_player_x := max(0, game.level_size.x - f32(PLAYER_WIDTH))
	if game.player.position.x > max_player_x {
		game.player.position.x = max_player_x
		if game.player.velocity.x > 0 {
			game.player.velocity.x = 0
		}
	}
}
