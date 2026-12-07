package sho_gun

import fmt "core:fmt"
import rl "vendor:raylib"

// Draw a line of text centered in the game window.
draw_centered_text :: proc(text: cstring, y, font_size: i32, color: rl.Color) {
	screen_width := rl.GetRenderWidth()
	scale := screen_scale()
	scaled_font_size := max(1, i32(f32(font_size) * scale))
	x := (screen_width - rl.MeasureText(text, scaled_font_size)) / 2
	rl.DrawText(text, x, i32(f32(y) * scale), scaled_font_size, color)
}

// Scale UI and text to fit the current window size.
screen_scale :: proc() -> f32 {
	scale_x := f32(rl.GetRenderWidth()) / f32(WINDOW_WIDTH)
	scale_y := f32(rl.GetRenderHeight()) / f32(WINDOW_HEIGHT)
	return min(scale_x, scale_y)
}

// Keep the camera inside a level, or center it when the level is smaller than the view.
clamp_camera_axis :: proc(target, world_size, half_view, shake_offset, zoom: f32) -> f32 {
	if world_size <= half_view * 2 {
		return world_size / 2
	}
	min_target := half_view + shake_offset / zoom
	max_target := world_size - half_view + shake_offset / zoom
	return max(min_target, min(target, max_target))
}

// Keep the player centered while adding the current screen shake.
game_camera :: proc(game: Game) -> rl.Camera2D {
	zoom := 1.75 * screen_scale()
	half_view_width := f32(rl.GetRenderWidth()) / (2 * zoom)
	half_view_height := f32(rl.GetRenderHeight()) / (2 * zoom)
	target := rl.Vector2{
		game.player.position.x + f32(PLAYER_WIDTH) / 2,
		game.player.position.y + f32(PLAYER_HEIGHT) / 2,
	}
	target.x = clamp_camera_axis(
		target.x,
		game.level_size.x,
		half_view_width,
		game.camera_shake_offset.x,
		zoom,
	)
	target.y = clamp_camera_axis(
		target.y,
		game.level_size.y,
		half_view_height,
		game.camera_shake_offset.y,
		zoom,
	)
	return rl.Camera2D{
		offset = rl.Vector2{
			f32(rl.GetRenderWidth()) / 2 + game.camera_shake_offset.x,
			f32(rl.GetRenderHeight()) / 2 + game.camera_shake_offset.y,
		},
		target = target,
		zoom = zoom,
	}
}

// Draw the slash frame currently selected by the sword update.
draw_slash_effect :: proc(game: Game) {
	if !game.slash_effect_active {
		return
	}

	slash_texture := game.light_slash_texture
	frame_count := SLASH_EFFECT_FRAME_COUNT
	frame_rate := f32(SLASH_EFFECT_FPS)
	switch game.slash_type {
	case .LIGHT:
		slash_texture = game.light_slash_texture
	case .REGULAR:
		slash_texture = game.regular_slash_texture
	case .GROUP:
		slash_texture = game.group_slash_texture
		frame_count = ARMED_GROUP_FRAME_COUNT
		frame_rate = SWORD_GROUP_FPS
	}
	if slash_texture.id == 0 {
		return
	}

	frame_index := min(int(game.slash_effect_elapsed * frame_rate), frame_count - 1)
	slash_center := game.slash_effect_position
	rl.DrawTexturePro(
		slash_texture,
		rl.Rectangle{f32(frame_index * 550), 0, 550, 400},
		rl.Rectangle{slash_center.x, slash_center.y, 112, 82},
		rl.Vector2{56, 41},
		game.slash_effect_angle,
		rl.Color{255, 255, 255, 220},
	)
}

draw_key :: proc(game: Game) {
	// Show the key at its pickup location or above the player after collection.
	if !game.key_available && !game.has_key {
		return
	}
	key_center := rl.Vector2{}
	if game.has_key {
		key_center = rl.Vector2{
			game.player.position.x + f32(PLAYER_WIDTH) / 2,
			game.player.position.y - 14,
		}
	} else {
		key_center = rl.Vector2{
			game.key_position.x + game.key_size.x / 2,
			game.key_position.y + game.key_size.y / 2,
		}
	}
	destination := rl.Rectangle{key_center.x - 16, key_center.y - 16, 32, 32}
	if game.key_texture.id == 0 {
		rl.DrawRectangleRec(destination, rl.GOLD)
		return
	}
	frame := int(game.key_animation_time * 12) % 24
	rl.DrawTexturePro(
		game.key_texture,
		rl.Rectangle{f32(frame * 32), 0, 32, 32},
		destination,
		rl.Vector2{},
		0,
		rl.WHITE,
	)
}

draw_ammo_pickups :: proc(game: Game) {
	// Use a colored placeholder if the pickup texture could not be loaded.
	for pickup in game.ammo_pickups {
		destination := rl.Rectangle{
			pickup.position.x,
			pickup.position.y,
			pickup.size.x,
			pickup.size.y,
		}
		if game.ammo_texture.id == 0 {
			rl.DrawRectangleRec(destination, rl.ORANGE)
			continue
		}
		rl.DrawTexturePro(
			game.ammo_texture,
			rl.Rectangle{0, 0, f32(game.ammo_texture.width), f32(game.ammo_texture.height)},
			destination,
			rl.Vector2{},
			0,
			rl.WHITE,
		)
	}
}

// Draw a cast frame from the 200px sorcerer strip, aligned by its feet.
draw_sorcerer :: proc(game: Game, enemy: Enemy) {
	frame := 0
	if enemy.state == .ATTACK {
		frame = enemy.animation_frame
	} else if enemy.state == .DEAD {
		frame = SORCERER_FRAME_COUNT - 1
	}
	source_width := f32(SORCERER_FRAME_WIDTH)
	source_x := f32(frame * SORCERER_FRAME_WIDTH)
	if enemy.patrol_direction < 0 {
		source_width = -source_width
	}
	render_size := f32(SORCERER_FRAME_WIDTH) * SORCERER_RENDER_SCALE
	foot_y := enemy.position.y + SORCERER_HEIGHT
	tint := rl.WHITE
	if enemy.hit_flash_timer > 0 {
		tint = rl.Color{255, 205, 160, 255}
	}
	rl.DrawTexturePro(
		game.sorcerer_texture,
		rl.Rectangle{source_x, 0, source_width, f32(SORCERER_FRAME_HEIGHT)},
		rl.Rectangle{
			enemy.position.x + SORCERER_WIDTH / 2 - render_size / 2,
			foot_y - 184 * SORCERER_RENDER_SCALE,
			render_size,
			render_size,
		},
		rl.Vector2{},
		0,
		tint,
	)
}

// Choose the Knight strip and align the sprite to its feet.
draw_enemy :: proc(game: Game, enemy: Enemy) {
	// Route special enemies to their own sprite sheets before drawing Knights.
	if enemy.is_gollux {
		texture := game.gollux_animations.idle
		switch enemy.state {
		case .IDLE:
			texture = game.gollux_animations.idle
		case .PATROL, .CHASE:
			texture = game.gollux_animations.move
		case .ATTACK:
			texture = game.gollux_animations.attack
		case .HURT, .DEAD:
			texture = game.gollux_animations.hit
		}
		if texture.id == 0 {
			rl.DrawRectangleRec(
				rl.Rectangle{enemy.position.x, enemy.position.y, GOLLUX_WIDTH, GOLLUX_HEIGHT},
				rl.BROWN,
			)
			return
		}
		frame := max(0, enemy.animation_frame)
		if enemy.state == .DEAD {
			frame = GOLLUX_HIT_FRAME_COUNT - 1
		} else if enemy.state == .IDLE {
			frame = int(enemy.animation_time * GOLLUX_IDLE_FPS) % GOLLUX_IDLE_FRAME_COUNT
		}
		source := gollux_animation_source(enemy.state, frame)
		if enemy.patrol_direction < 0 {
			source.width = -source.width
		}
		tint := rl.WHITE
		if enemy.hit_flash_timer > 0 {
			tint = rl.Color{255, 205, 160, 255}
		}
		rl.DrawTexturePro(
			texture,
			source,
			rl.Rectangle{
				enemy.position.x + GOLLUX_WIDTH / 2 - GOLLUX_RENDER_SIZE / 2,
				enemy.position.y + GOLLUX_HEIGHT - GOLLUX_RENDER_SIZE,
				GOLLUX_RENDER_SIZE,
				GOLLUX_RENDER_SIZE,
			},
			rl.Vector2{},
			0,
			tint,
		)
		return
	}
	if enemy.is_sorcerer {
		if game.sorcerer_texture.id != 0 {
			draw_sorcerer(game, enemy)
		} else {
			rl.DrawRectangleRec(
				rl.Rectangle{enemy.position.x, enemy.position.y, SORCERER_WIDTH, SORCERER_HEIGHT},
				rl.PURPLE,
			)
		}
		return
	}

	texture := game.enemy_animations.idle
	frame_width := ENEMY_IDLE_FRAME_WIDTH
	frame_count := ENEMY_IDLE_FRAME_COUNT
	facing_left := enemy.patrol_direction < 0
	switch enemy.state {
	case .IDLE:
		texture = game.enemy_animations.idle
		frame_width = ENEMY_IDLE_FRAME_WIDTH
		frame_count = ENEMY_IDLE_FRAME_COUNT
	case .PATROL, .CHASE:
		texture = game.enemy_animations.run
		frame_width = ENEMY_RUN_FRAME_WIDTH
		frame_count = ENEMY_RUN_FRAME_COUNT
	case .ATTACK:
		texture = game.enemy_animations.attack
		frame_width = ENEMY_ATTACK_FRAME_WIDTH
		frame_count = ENEMY_ATTACK_FRAME_COUNT
	case .HURT:
		texture = game.enemy_animations.idle
		frame_width = ENEMY_IDLE_FRAME_WIDTH
		frame_count = ENEMY_IDLE_FRAME_COUNT
	case .DEAD:
		texture = game.enemy_animations.death
		frame_width = ENEMY_DEATH_FRAME_WIDTH
		frame_count = ENEMY_DEATH_FRAME_COUNT
	}

	dimensions := enemy_size(enemy)
	if texture.id == 0 {
		rl.DrawRectangleRec(
			rl.Rectangle{enemy.position.x, enemy.position.y, dimensions.x, dimensions.y},
			rl.RED,
		)
		return
	}

	source_width := f32(frame_width)
	if facing_left {
		source_width = -source_width
	}
	render_width := f32(frame_width) * ENEMY_RENDER_SCALE
	render_height := f32(ENEMY_FRAME_HEIGHT) * ENEMY_RENDER_SCALE
	render_bottom_padding := f32(ENEMY_FRAME_HEIGHT - ENEMY_FRAME_FOOT_Y) * ENEMY_RENDER_SCALE
	tint := rl.WHITE
	if enemy.hit_flash_timer > 0 {
		tint = rl.Color{255, 205, 160, 255}
	}
	rl.DrawTexturePro(
		texture,
		rl.Rectangle{
			f32(min(enemy.animation_frame, frame_count - 1) * frame_width),
			0,
			source_width,
			f32(ENEMY_FRAME_HEIGHT),
		},
		rl.Rectangle{
			enemy.position.x + dimensions.x / 2 - render_width / 2,
			enemy.position.y + dimensions.y - render_height + render_bottom_padding,
			render_width,
			render_height,
		},
		rl.Vector2{},
		0,
		tint,
	)
}

draw_boss :: proc(game: Game) {
	boss := game.boss
	// Boss animation and sprite are absent until an LDtk Boss entity was loaded.
	if !boss.active {
		return
	}

	texture := game.boss_animations.idle
	cell_width := 128
	switch boss.animation {
	case .IDLE:
		texture = game.boss_animations.idle
	case .WALK:
		texture = game.boss_animations.walk
	case .IDLE_TO_RUN:
		texture = game.boss_animations.idle_to_run
	case .RUN:
		texture = game.boss_animations.run
	case .RUN_TO_IDLE:
		texture = game.boss_animations.run_to_idle
	case .ATTACK:
		texture = game.boss_animations.attack
		cell_width = 200
	case .ATTACK2:
		texture = game.boss_animations.attack2
		cell_width = 200
	case .TAUNT:
		texture = game.boss_animations.taunt
	case .HURT:
		texture = game.boss_animations.hurt
	case .DEATH:
		texture = game.boss_animations.death
		cell_width = 160
	}
	if texture.id == 0 {
		color := rl.ORANGE
		if boss.health <= 0 {
			color = rl.DARKGRAY
		}
		rl.DrawRectangleRec(boss_hurtbox(boss), color)
		return
	}

	frame := boss_animation_frame(boss.animation, boss.animation_elapsed)
	source_width := f32(cell_width)
	destination_width := f32(cell_width) * FIRE_DEMON_SCALE
	destination_x := boss.position.x - FIRE_DEMON_FEET_X
	if boss.facing_left {
		source_width = -source_width
		destination_x = boss.position.x - (destination_width - FIRE_DEMON_FEET_X)
	}
	tint := rl.WHITE
	if boss.hit_flash_timer > 0 {
		tint = rl.Color{255, 205, 160, 255}
	}
	rl.DrawTexturePro(
		texture,
		rl.Rectangle{f32(frame * cell_width), 0, source_width, 112},
		rl.Rectangle{
			destination_x,
			boss.position.y - FIRE_DEMON_FEET_Y,
			destination_width,
			112 * FIRE_DEMON_SCALE,
		},
		rl.Vector2{},
		0,
		tint,
	)
}

draw_level_tiles :: proc(texture: rl.Texture2D, tiles: [dynamic]Level_Tile) {
	// Flip atlas source rectangles when LDtk marks a tile as mirrored.
	if texture.id == 0 {
		return
	}
	for tile in tiles {
		source_width := f32(16)
		source_height := f32(16)
		if tile.flip_flags & 1 != 0 {
			source_width = -source_width
		}
		if tile.flip_flags & 2 != 0 {
			source_height = -source_height
		}
		rl.DrawTexturePro(
			texture,
			rl.Rectangle{tile.source.x, tile.source.y, source_width, source_height},
			rl.Rectangle{tile.position.x, tile.position.y, 16, 16},
			rl.Vector2{},
			0,
			rl.WHITE,
		)
	}
}

draw_debug_bounds :: proc(bounds: rl.Rectangle, label: cstring, tint: rl.Color) {
	rl.DrawRectangleLinesEx(bounds, 1, tint)
	rl.DrawText(label, i32(bounds.x), i32(bounds.y) - 12, 10, tint)
}

draw_debug_marker :: proc(label: cstring, position: rl.Vector2, tint: rl.Color) {
	draw_debug_bounds(
		rl.Rectangle{position.x - 8, position.y - 8, 16, 16},
		label,
		tint,
	)
}

draw_debug_colliders :: proc(game: Game) {
	// Draw runtime collision shapes and LDtk markers on top of the game world.
	draw_debug_bounds(
		rl.Rectangle{
			game.player.position.x,
			game.player.position.y,
			f32(PLAYER_WIDTH),
			f32(PLAYER_HEIGHT),
		},
		"Player",
		rl.GREEN,
	)
	for wall in game.walls {
		rl.DrawRectangleLinesEx(
			rl.Rectangle{wall.position.x, wall.position.y, wall.size.x, wall.size.y},
			1,
			rl.RED,
		)
	}
	for platform in game.platforms {
		rl.DrawRectangleLinesEx(
			rl.Rectangle{platform.position.x, platform.position.y, platform.size.x, platform.size.y},
			1,
			rl.YELLOW,
		)
	}
	for spike in game.spikes {
		rl.DrawRectangleLinesEx(
			rl.Rectangle{spike.position.x, spike.position.y, spike.size.x, spike.size.y},
			1,
			rl.ORANGE,
		)
	}
	for portal in game.portals {
		draw_debug_bounds(
			rl.Rectangle{portal.position.x, portal.position.y, portal.size.x, portal.size.y},
			"Portal",
			rl.SKYBLUE,
		)
	}
	for enemy in game.enemies {
		size := enemy_size(enemy)
		draw_debug_bounds(
			rl.Rectangle{enemy.position.x, enemy.position.y, size.x, size.y},
			"Enemy",
			rl.PURPLE,
		)
		if enemy.state == .ATTACK {
			if enemy.is_gollux && enemy.animation_frame >= GOLLUX_ATTACK_HIT_FRAME {
				attack_width := game.balance.gollux_attack_range + GOLLUX_WIDTH / 2
				attack_box := rl.Rectangle{
					enemy.position.x + GOLLUX_WIDTH / 2,
					enemy.position.y,
					attack_width,
					GOLLUX_HEIGHT,
				}
				if enemy.patrol_direction < 0 {
					attack_box.x -= attack_width
				}
				draw_debug_bounds(attack_box, "Gollux Attack", rl.RED)
			} else if !enemy.is_gollux && !enemy.is_sorcerer &&
			          enemy.animation_frame >= ENEMY_ATTACK_HIT_FRAME &&
			          enemy.animation_frame <= ENEMY_ATTACK_HIT_END_FRAME {
				attack_range := game.balance.knight_attack_range + 12
				enemy_center := rl.Vector2{
					enemy.position.x + ENEMY_WIDTH / 2,
					enemy.position.y + ENEMY_HEIGHT / 2,
				}
				draw_debug_bounds(
					rl.Rectangle{
						enemy_center.x - attack_range,
						enemy_center.y - attack_range,
						attack_range * 2,
						attack_range * 2,
					},
					"Knight Strike 1",
					rl.RED,
				)
			} else if !enemy.is_gollux && !enemy.is_sorcerer &&
			          enemy.animation_frame >= ENEMY_ATTACK_FOLLOWUP_FRAME &&
			          enemy.animation_frame <= ENEMY_ATTACK_FOLLOWUP_END_FRAME {
				attack_range := game.balance.knight_attack_range + 12
				enemy_center := rl.Vector2{
					enemy.position.x + ENEMY_WIDTH / 2,
					enemy.position.y + ENEMY_HEIGHT / 2,
				}
				draw_debug_bounds(
					rl.Rectangle{
						enemy_center.x - attack_range,
						enemy_center.y - attack_range,
						attack_range * 2,
						attack_range * 2,
					},
					"Knight Strike 2",
					rl.RED,
				)
			}
		}
	}
	for pickup in game.ammo_pickups {
		draw_debug_bounds(
			rl.Rectangle{pickup.position.x, pickup.position.y, pickup.size.x, pickup.size.y},
			"Ammo",
			rl.ORANGE,
		)
	}
	if game.key_available {
		draw_debug_bounds(
			rl.Rectangle{game.key_position.x, game.key_position.y, game.key_size.x, game.key_size.y},
			"Key",
			rl.GOLD,
		)
	} else if game.has_key {
		key_position := rl.Vector2{
			game.player.position.x + f32(PLAYER_WIDTH) / 2 - 16,
			game.player.position.y - 30,
		}
		draw_debug_bounds(
			rl.Rectangle{key_position.x, key_position.y, 32, 32},
			"Key",
			rl.GOLD,
		)
	}
	if game.boss_entrance_available {
		draw_debug_bounds(
			rl.Rectangle{
				game.boss_entrance_position.x,
				game.boss_entrance_position.y,
				game.boss_entrance_size.x,
				game.boss_entrance_size.y,
			},
			"Boss Entrance",
			rl.MAROON,
		)
	}
	if game.starting_teleport_available {
		draw_debug_bounds(
			rl.Rectangle{
				game.starting_teleport_position.x,
				game.starting_teleport_position.y,
				game.starting_teleport_size.x,
				game.starting_teleport_size.y,
			},
			"Starting Teleport",
			rl.SKYBLUE,
		)
	}
	if game.starting_zone_found {
		draw_debug_marker("Starting Zone", game.starting_zone_position, rl.LIME)
	}
	if game.boss_location_found {
		draw_debug_marker("Boss Location", game.boss_location, rl.RED)
	}
	draw_debug_bounds(
		rl.Rectangle{
			game.player_spawn.x,
			game.player_spawn.y,
			f32(PLAYER_WIDTH),
			f32(PLAYER_HEIGHT),
		},
		"Player Spawn",
		rl.GREEN,
	)
	for spawn in game.enemy_spawn_points {
		draw_debug_marker("Enemy Spawn", spawn, rl.PURPLE)
	}
	for spawn in game.sorcerer_spawn_points {
		draw_debug_marker("Sorcerer Spawn", spawn, rl.PINK)
	}
	for spawn in game.gollux_spawn_points {
		draw_debug_marker("Gollux Spawn", spawn, rl.PURPLE)
	}
	if game.boss_spawn_found {
		draw_debug_marker("Boss Spawn", game.boss_spawn, rl.ORANGE)
	}
	if game.boss.active && game.boss.health > 0 {
		rl.DrawRectangleLinesEx(boss_hurtbox(game.boss), 1, rl.ORANGE)
		if game.boss.animation == .ATTACK || game.boss.animation == .ATTACK2 {
			frame := boss_animation_frame(game.boss.animation, game.boss.animation_elapsed)
			hitbox := boss_hitbox(
				game.boss.animation,
				frame,
				game.boss.facing_left,
				game.boss.position,
			)
			if hitbox.width > 0 {
				draw_debug_bounds(hitbox, "Boss Attack", rl.RED)
			}
		}
	}
	if game.weapon_mode == .SWORD && game.slash_effect_active {
		slash_range := game.balance.sword_light_range
		if game.slash_type == .REGULAR {
			slash_range = game.balance.sword_regular_range
		} else if game.slash_type == .GROUP {
			slash_range = game.balance.sword_group_range
		}
		player_center := rl.Vector2{
			game.player.position.x + f32(PLAYER_WIDTH) / 2,
			game.player.position.y + f32(PLAYER_HEIGHT) / 2,
		}
		draw_debug_bounds(
			rl.Rectangle{
				player_center.x - slash_range,
				player_center.y - slash_range,
				slash_range * 2,
				slash_range * 2,
			},
			"Sword Attack Range",
			rl.LIME,
		)
	}
	for projectile in game.projectiles {
		radius := projectile.radius
		draw_debug_bounds(
			rl.Rectangle{
				projectile.position.x - radius,
				projectile.position.y - radius,
				radius * 2,
				radius * 2,
			},
			"Player Bullet",
			rl.ORANGE,
		)
	}
	for orb in game.sorcerer_orbs {
		radius := orb.radius
		draw_debug_bounds(
			rl.Rectangle{
				orb.position.x - radius,
				orb.position.y - radius,
				radius * 2,
				radius * 2,
			},
			"Sorcerer Orb",
			rl.PINK,
		)
	}
}

draw_debug_overlay :: proc(game: Game) {
	// Gather live values into a compact panel for debugging.
	scale := screen_scale()
	font_size := max(12, i32(16 * scale))
	line_height := max(16, i32(20 * scale))
	x := max(1, i32(10 * scale))
	y := max(1, i32(10 * scale))
	line1 := fmt.ctprintf("DEBUG ON (F3 to toggle) | Damage: OFF | FPS: {}", rl.GetFPS())
	line2 := fmt.ctprintf(
		"Level: {} | Player: ({:.1f}, {:.1f})",
		game.level_index,
		game.player.position.x,
		game.player.position.y,
	)
	key_status := cstring("No")
	if game.has_key {
		key_status = "Yes"
	}
	line3 := fmt.ctprintf(
		"Health: {} | Ammo: {} | Key: {}",
		game.player.health,
		game.shotgun_ammo,
		key_status,
	)
	boss_status := cstring("Inactive")
	if game.boss.active {
		boss_status = fmt.ctprintf("{:.0f} HP", game.boss.health)
	}
	line4 := fmt.ctprintf(
		"Velocity: ({:.1f}, {:.1f}) | Enemies: {} | Pellets: {} | Orbs: {} | Boss: {}",
		game.player.velocity.x,
		game.player.velocity.y,
		len(game.enemies),
		len(game.projectiles),
		len(game.sorcerer_orbs),
		boss_status,
	)
	text_width := max(
		rl.MeasureText(line1, font_size),
		max(
			rl.MeasureText(line2, font_size),
			max(rl.MeasureText(line3, font_size), rl.MeasureText(line4, font_size)),
		),
	)
	rl.DrawRectangle(
		x - i32(5 * scale),
		y - i32(5 * scale),
		text_width + i32(10 * scale),
		line_height * 4 + i32(10 * scale),
		rl.Color{0, 0, 0, 190},
	)
	rl.DrawText(line1, x, y, font_size, rl.LIME)
	rl.DrawText(line2, x, y + line_height, font_size, rl.RAYWHITE)
	rl.DrawText(line3, x, y + line_height * 2, font_size, rl.RAYWHITE)
	rl.DrawText(line4, x, y + line_height * 3, font_size, rl.RAYWHITE)
}

draw_player_health_ui :: proc(game: Game) {
	// The icon shows the health state; small sprites show each remaining health point.
	scale := screen_scale()
	icon_size := 40 * scale
	health_size := 28 * scale
	shake_x := game.health_ui_shake_offset.x * scale
	shake_y := game.health_ui_shake_offset.y * scale
	icon_x := 16 * scale + shake_x
	icon_y := f32(rl.GetRenderHeight()) - 16 * scale - icon_size + shake_y

	if game.player_icon_texture.id != 0 {
		rl.DrawTexturePro(
			game.player_icon_texture,
			rl.Rectangle{f32(player_health_icon_frame(game.player.health) * 16), 0, 16, 16},
			rl.Rectangle{icon_x, icon_y, icon_size, icon_size},
			rl.Vector2{},
			0,
			rl.WHITE,
		)
	}

	health_tint := rl.WHITE
	if game.player.health == 1 && int(game.health_ui_time * 8) % 2 == 0 {
		health_tint = rl.Color{255, 255, 255, 0}
	}
	health_y := icon_y + (icon_size - health_size) / 2
	health_start_x := icon_x + icon_size + 10 * scale
	for health_index in 0..<max(0, game.player.health) {
		health_x := health_start_x + f32(health_index) * (health_size + 5 * scale)
		if game.player_health_texture.id != 0 {
			rl.DrawTexturePro(
				game.player_health_texture,
				rl.Rectangle{0, 0, 16, 16},
				rl.Rectangle{health_x, health_y, health_size, health_size},
				rl.Vector2{},
				0,
				health_tint,
			)
		}
	}
}

// The boss HUD belongs only to the active fight in level 5.
boss_health_ui_visible :: proc(game: Game) -> bool {
	return game.state == .PLAYING &&
	       game.level_index == BOSS_DESTINATION_LEVEL &&
	       game.boss.active &&
	       game.boss.health > 0
}

// Draw a screen-space name and health bar that shrink with boss health.
draw_boss_health_ui :: proc(game: Game) {
	if !boss_health_ui_visible(game) {
		return
	}

	scale := screen_scale()
	bar_width := 420 * scale
	bar_height := 18 * scale
	bar_x := (f32(rl.GetRenderWidth()) - bar_width) / 2
	bar_y := i32(42 * scale)
	name := cstring("DEMON LORD")
	name_font_size := max(1, i32(24 * scale))
	name_x := (rl.GetRenderWidth() - rl.MeasureText(name, name_font_size)) / 2
	rl.DrawText(name, name_x, i32(12 * scale), name_font_size, rl.RAYWHITE)

	bar := rl.Rectangle{bar_x, f32(bar_y), bar_width, bar_height}
	rl.DrawRectangleRec(bar, rl.Color{30, 18, 22, 230})
	fill_width := bar_width * clamp(game.boss.health / FIRE_DEMON_HEALTH, 0, 1)
	if fill_width > 0 {
		rl.DrawRectangleRec(
			rl.Rectangle{bar_x, f32(bar_y), fill_width, bar_height},
			rl.Color{210, 48, 36, 255},
		)
	}
	rl.DrawRectangleLinesEx(bar, max(1, scale * 2), rl.Color{255, 215, 150, 255})
}

draw_death_player_icon :: proc(game: Game) {
	// Enlarge the player icon so the death screen is visually distinct.
	scale := screen_scale()
	size := 128 * scale
	margin := 24 * scale
	icon_x := margin
	icon_y := f32(rl.GetRenderHeight()) - margin - size
	rl.DrawRectangleRec(
		rl.Rectangle{icon_x - 8 * scale, icon_y - 8 * scale, size + 16 * scale, size + 16 * scale},
		rl.Color{35, 18, 25, 230},
	)
	if game.player_icon_texture.id != 0 {
		rl.DrawTexturePro(
			game.player_icon_texture,
			rl.Rectangle{f32(player_health_icon_frame(0) * 16), 0, 16, 16},
			rl.Rectangle{icon_x, icon_y, size, size},
			rl.Vector2{},
			0,
			rl.WHITE,
		)
	} else {
		rl.DrawRectangleRec(rl.Rectangle{icon_x, icon_y, size, size}, rl.DARKGRAY)
		rl.DrawText("X", i32(icon_x + size / 2 - 16), i32(icon_y + size / 2 - 32), 64, rl.RED)
	}
}

draw_shotgun_ammo_ui :: proc(game: Game) {
	scale := screen_scale()
	font_size := max(1, i32(18 * scale))
	text := fmt.ctprintf("SHELLS: %d / %d", game.shotgun_ammo, game.balance.shotgun_max_ammo)
	x := rl.GetRenderWidth() - rl.MeasureText(text, font_size) - i32(16 * scale)
	y := i32(16 * scale)
	rl.DrawText(text, x, y, font_size, rl.RAYWHITE)
}

draw_level_background :: proc(game: Game) {
	// Pick the background texture that matches the current LDtk level.
	texture := rl.Texture2D{}
	switch game.level_background.texture_index {
	case LEVEL_BACKGROUND_1_INDEX:
		texture = game.level_background_images.background1
	case LEVEL_BACKGROUND_2_INDEX:
		texture = game.level_background_images.background2
	case LEVEL_BACKGROUND_3_INDEX:
		texture = game.level_background_images.background3
	case LEVEL_BACKGROUND_4A_INDEX:
		texture = game.level_background_images.background4a
	case LEVEL_BACKGROUND_4B_INDEX:
		texture = game.level_background_images.background4b
	}
	if texture.id == 0 || game.level_background.source.width <= 0 {
		return
	}
	rl.DrawTexturePro(
		texture,
		game.level_background.source,
		game.level_background.destination,
		rl.Vector2{},
		0,
		rl.WHITE,
	)
}

// Stretch a background image across a screen before drawing its UI.
draw_screen_background :: proc(texture: rl.Texture2D) {
	if texture.id == 0 {
		return
	}
	rl.DrawTexturePro(
		texture,
		rl.Rectangle{0, 0, f32(texture.width), f32(texture.height)},
		rl.Rectangle{0, 0, f32(rl.GetRenderWidth()), f32(rl.GetRenderHeight())},
		rl.Vector2{},
		0,
		rl.WHITE,
	)
}

// Draw the current screen, including the world when gameplay is active.
render_game :: proc(game: Game) {
	rl.BeginDrawing()
	defer rl.EndDrawing()

	rl.ClearBackground(rl.Color{18, 20, 29, 255})
	// Menus are drawn without a camera; gameplay is drawn in the world camera below.
	switch game.state {
	case .TITLE:
		draw_screen_background(game.level_background_images.background4b)
		draw_centered_text("SHO-GUN", 150, 56, rl.RAYWHITE)
		if game.menu_selection == 0 {
			draw_centered_text("> START GAME", 320, 24, rl.SKYBLUE)
		} else {
			draw_centered_text("  START GAME", 320, 24, rl.LIGHTGRAY)
		}
		if game.menu_selection == 1 {
			draw_centered_text("> TUTORIAL", 360, 24, rl.SKYBLUE)
		} else {
			draw_centered_text("  TUTORIAL", 360, 24, rl.LIGHTGRAY)
		}
		if game.menu_selection == 2 {
			draw_centered_text("> SETTINGS", 400, 24, rl.SKYBLUE)
		} else {
			draw_centered_text("  SETTINGS", 400, 24, rl.LIGHTGRAY)
		}
		if game.assets_loaded {
			draw_centered_text("Assets loaded", WINDOW_HEIGHT - 34, 18, rl.GREEN)
		} else {
			draw_centered_text("Asset loading failed", WINDOW_HEIGHT - 34, 18, rl.RED)
		}
	case .SETTINGS:
		draw_screen_background(game.level_background_images.background4b)
		draw_centered_text("SETTINGS", 120, 42, rl.RAYWHITE)
		difficulty_color := rl.LIGHTGRAY
		difficulty_prefix := cstring("  ")
		if game.settings_menu_selection == 0 {
			difficulty_color = rl.SKYBLUE
			difficulty_prefix = "> "
		}
		difficulty_name := cstring("NORMAL")
		if game.difficulty == .HARD {
			difficulty_name = "HARD (1 HP)"
		}
		draw_centered_text(
			fmt.ctprintf("{}DIFFICULTY: {}", difficulty_prefix, difficulty_name),
			220,
			24,
			difficulty_color,
		)

		volume_color := rl.LIGHTGRAY
		volume_prefix := cstring("  ")
		if game.settings_menu_selection == 1 {
			volume_color = rl.SKYBLUE
			volume_prefix = "> "
		}
		volume_percent := int(game.audio_volume * 100)
		draw_centered_text(
			fmt.ctprintf("%sVOLUME: %d%%", volume_prefix, volume_percent),
			265,
			24,
			volume_color,
		)
		draw_centered_text("UP/DOWN: SELECT   LEFT/RIGHT: ADJUST", 350, 18, rl.LIGHTGRAY)
		draw_centered_text("ENTER: TOGGLE DIFFICULTY   E: BACK", 380, 18, rl.LIGHTGRAY)
	case .TUTORIAL:
		draw_screen_background(game.level_background_images.background4b)
		draw_centered_text("TUTORIAL", 110, 42, rl.RAYWHITE)
		draw_centered_text("A/D: MOVE   SPACE: JUMP   LEFT CLICK: SHOOT + RECOIL", 200, 24, rl.LIGHTGRAY)
		draw_centered_text("Q: SWITCH   SWORD: CLICK LIGHT / HOLD GROUP / RIGHT CLICK REGULAR", 240, 18, rl.LIGHTGRAY)
	case .GAME_OVER:
		draw_screen_background(game.level_background_images.background3)
		rl.DrawRectangle(0, 0, rl.GetRenderWidth(), rl.GetRenderHeight(), rl.Color{0, 0, 0, 0})
		draw_centered_text("YOU DIED", 145, 64, rl.RED)
		draw_centered_text("Press E to return to the menu", 235, 24, rl.RAYWHITE)
		draw_centered_text("Press SPACE to start over", 275, 24, rl.RED)
		draw_death_player_icon(game)
	case .VICTORY:
		draw_centered_text("YOU'VE WON", 145, 64, rl.GREEN)
		draw_centered_text("Press E to return to the menu", 235, 24, rl.RAYWHITE)
		draw_centered_text("Press SPACE to start over", 275, 24, rl.GREEN)
	case .PAUSED:
		draw_centered_text("GAME PAUSED", 200, 40, rl.RAYWHITE)
		draw_centered_text("M/Enter: Resume   E: Return to menu", 270, 20, rl.SKYBLUE)
	case .PLAYING:
		// Follow the player and apply shake to the game world.
		rl.BeginMode2D(game_camera(game))

		draw_level_background(game)

		// Draw backgrounds first so the main level tiles stay in front.
		draw_level_tiles(game.background_tileset, game.background_tiles)

		// Draw LDtk foreground tiles, falling back to collision rectangles if its art failed to load.
		// Prefer authored level tiles, with simple rectangles as a loading fallback.
		if game.level_tileset.id != 0 {
			draw_level_tiles(game.level_tileset, game.level_tiles)
		} else {
			for platform in game.platforms {
				rl.DrawRectangleRec(
					rl.Rectangle{
						platform.position.x,
						platform.position.y,
						platform.size.x,
						platform.size.y,
					},
					rl.Color{100, 106, 122, 255},
				)
			}
		}
		draw_level_tiles(game.spike_tileset, game.spike_tiles)

		draw_slash_effect(game)
		draw_ammo_pickups(game)
		player_is_flashing :=
			game.player.hit_flash_timer > 0 && int(game.player.hit_flash_timer * 20) % 2 == 0
		player_tint := rl.WHITE
		if player_is_flashing {
			player_tint = rl.Color{255, 115, 115, 255}
		}

		// Draw the current sprite frame, flipping it when the player aims left.
		// Draw the selected player sheet, falling back to a colored rectangle if needed.
		if game.weapon_mode == .SWORD && game.armed_player_texture.id != 0 {
			flip_horizontally := game.player.facing_left &&
				!(game.sword_attack_active && game.slash_type != .GROUP && game.swing_direction == .LEFT)
			source_width := f32(ARMED_FRAME_WIDTH)
			source_x := f32(game.player.animation_frame * ARMED_FRAME_WIDTH)
			draw_origin_x := f32(ARMED_ORIGIN_X)
			if flip_horizontally {
				source_width = -source_width
				draw_origin_x = f32(ARMED_FRAME_WIDTH - ARMED_ORIGIN_X - PLAYER_WIDTH)
			}
			rl.DrawTexturePro(
				game.armed_player_texture,
				rl.Rectangle{
					source_x,
					f32(game.player.animation_row * ARMED_FRAME_HEIGHT),
					source_width,
					f32(ARMED_FRAME_HEIGHT),
				},
				rl.Rectangle{
					game.player.position.x - draw_origin_x,
					game.player.position.y - f32(ARMED_ORIGIN_Y),
					f32(ARMED_FRAME_WIDTH),
					f32(ARMED_FRAME_HEIGHT),
				},
				rl.Vector2{},
				0,
				player_tint,
			)
		} else if game.player_texture.id != 0 {
			source_width := f32(PLAYER_SPRITE_FRAME_WIDTH)
			source_x := f32(game.player.animation_frame * PLAYER_SPRITE_FRAME_WIDTH)
			if game.player.facing_left {
				source_width = -source_width
			}
			rl.DrawTexturePro(
				game.player_texture,
				rl.Rectangle{
					source_x,
					f32(game.player.animation_row * PLAYER_SPRITE_FRAME_HEIGHT),
					source_width,
					f32(PLAYER_SPRITE_FRAME_HEIGHT),
				},
				rl.Rectangle{
					game.player.position.x,
					game.player.position.y,
					f32(PLAYER_WIDTH),
					f32(PLAYER_HEIGHT),
				},
				rl.Vector2{},
				0,
				player_tint,
			)
		} else {
			player_color := rl.SKYBLUE
			if player_is_flashing {
				player_color = rl.RED
			}
			rl.DrawRectangleRec(
				rl.Rectangle{
					game.player.position.x,
					game.player.position.y,
					f32(PLAYER_WIDTH),
					f32(PLAYER_HEIGHT),
				},
				player_color,
			)
		}
		draw_key(game)

		shotgun_anchor := rl.Vector2{
			game.player.position.x + f32(PLAYER_WIDTH) / 2,
			game.player.position.y + f32(PLAYER_HEIGHT) / 2,
		}
		if game.weapon_mode == .SHOTGUN && game.shotgun.texture.id != 0 {
			rl.DrawTexturePro(
				game.shotgun.texture,
				rl.Rectangle{0, 0, f32(game.shotgun.texture.width), f32(game.shotgun.texture.height)},
				rl.Rectangle{shotgun_anchor.x, shotgun_anchor.y, 40, 15},
				rl.Vector2{0, 7.5},
				game.shotgun.angle_degrees,
				rl.WHITE,
			)
		}
		// Draw projectiles and effects after the player so they remain visible.
		for orb in game.sorcerer_orbs {
			if game.sorcerer_orb_texture.id != 0 {
				frame := min(
					int(orb.animation_time * SORCERER_ORB_ANIMATION_FPS),
					SORCERER_ORB_FRAME_COUNT - 1,
				)
				rl.DrawTexturePro(
					game.sorcerer_orb_texture,
					rl.Rectangle{f32(frame * 16), 16, 16, 16},
					rl.Rectangle{
						orb.position.x - orb.radius,
						orb.position.y - orb.radius,
						orb.radius * 2,
						orb.radius * 2,
					},
					rl.Vector2{},
					0,
					rl.WHITE,
				)
			} else {
				rl.DrawCircleV(orb.position, orb.radius, rl.ORANGE)
			}
		}
		// Draw active projectiles.
		for projectile in game.projectiles {
			rl.DrawCircleV(projectile.position, projectile.radius, rl.ORANGE)
		}

		// Draw the impact animation frame for each recent terrain collision.
		for impact in game.impacts {
			if game.impact_texture.id == 0 {
				break
			}
			frame_index := min(int(impact.elapsed * IMPACT_ANIMATION_FPS), IMPACT_FRAME_COUNT - 1)
			rl.DrawTexturePro(
				game.impact_texture,
				rl.Rectangle{
					f32(frame_index * IMPACT_FRAME_WIDTH),
					0,
					f32(IMPACT_FRAME_WIDTH),
					f32(IMPACT_FRAME_HEIGHT),
				},
				rl.Rectangle{
					impact.position.x - 24,
					impact.position.y - 24,
					48,
					48,
				},
				rl.Vector2{0, 0},
				0,
				rl.WHITE,
			)
		}

		// Draw enemies and their optional debug values before the boss and HUD.
		for enemy in game.enemies {
			draw_enemy(game, enemy)
			enemy_dimensions := enemy_size(enemy)
			if game.debug_mode && enemy.state != .DEAD {
				health_text := fmt.ctprintf("Health = {:.1f}", enemy.health)
				health_text_x :=
					i32(enemy.position.x + enemy_dimensions.x / 2) -
					rl.MeasureText(health_text, 18) / 2
				rl.DrawText(health_text, health_text_x, i32(enemy.position.y) - 42, 18, rl.RAYWHITE)
				if !enemy.is_sorcerer && !enemy.is_gollux {
					speed_text := fmt.ctprintf("Speed = {:.1f}", enemy.speed)
					speed_text_x :=
						i32(enemy.position.x + enemy_dimensions.x / 2) -
						rl.MeasureText(speed_text, 18) / 2
					rl.DrawText(speed_text, speed_text_x, i32(enemy.position.y) - 22, 18, rl.RAYWHITE)
				}
			}
		}
		draw_boss(game)
		if game.debug_mode && game.boss.active && game.boss.health > 0 {
			health_text := fmt.ctprintf("Boss Health = {:.0f}", game.boss.health)
			health_text_x :=
				i32(game.boss.position.x) - rl.MeasureText(health_text, 18) / 2
			rl.DrawText(health_text, health_text_x, i32(game.boss.position.y) - 104, 18, rl.RAYWHITE)
		}
		// The debug panel stays visible above either the menu or the world.
		if game.debug_mode {
			draw_debug_colliders(game)
		}

		rl.EndMode2D()
		draw_boss_health_ui(game)
		draw_player_health_ui(game)
		draw_shotgun_ammo_ui(game)
	}
	if game.debug_mode {
		draw_debug_overlay(game)
	}
	fade_amount := f32(0)
	if game.game_entry_fade_timer > 0 {
		fade_amount = game.game_entry_fade_timer / GAME_ENTRY_FADE_DURATION
	}
	// Combine transition fades so overlapping transitions never reveal the world.
	if game.boss_transition_phase != .NONE {
		boss_fade_amount := f32(1)
		switch game.boss_transition_phase {
		case .NONE:
			boss_fade_amount = 0
		case .FADE_OUT:
			boss_fade_amount = clamp(game.boss_transition_timer / BOSS_FADE_DURATION, 0, 1)
		case .BLACK_HOLD:
			boss_fade_amount = 1
		case .FADE_IN:
			boss_fade_amount = 1 - clamp(game.boss_transition_timer / BOSS_FADE_DURATION, 0, 1)
		}
		fade_amount = max(fade_amount, boss_fade_amount)
	}
	if game.starting_teleport_phase != .NONE {
		teleport_fade_amount := f32(1)
		switch game.starting_teleport_phase {
		case .NONE:
			teleport_fade_amount = 0
		case .FADE_OUT:
			teleport_fade_amount = clamp(
				game.starting_teleport_timer / STARTING_TELEPORT_FADE_DURATION,
				0,
				1,
			)
		case .FADE_IN:
			teleport_fade_amount = 1 - clamp(
				game.starting_teleport_timer / STARTING_TELEPORT_FADE_DURATION,
				0,
				1,
			)
		}
		fade_amount = max(fade_amount, teleport_fade_amount)
	}
	if fade_amount > 0 {
		rl.DrawRectangle(
			0,
			0,
			rl.GetRenderWidth(),
			rl.GetRenderHeight(),
			rl.Color{0, 0, 0, u8(fade_amount * 255)},
		)
	}
	if game.death_fade_active {
		death_fade_amount := clamp(game.death_fade_timer / DEATH_FADE_DURATION, 0, 1)
		rl.DrawRectangle(
			0,
			0,
			rl.GetRenderWidth(),
			rl.GetRenderHeight(),
			rl.Color{0, 0, 0, u8(death_fade_amount * 255)},
		)
	}
	if game.victory_fade_active {
		victory_fade_amount := clamp(game.victory_fade_timer / VICTORY_FADE_DURATION, 0, 1)
		rl.DrawRectangle(
			0,
			0,
			rl.GetRenderWidth(),
			rl.GetRenderHeight(),
			rl.Color{0, 0, 0, u8(victory_fade_amount * 255)},
		)
	}
}
