package sho_gun

import math "core:math"
import rl "vendor:raylib"

PROJECTILE_RADIUS :: 4.0
IMPACT_FRAME_WIDTH :: 64
IMPACT_FRAME_HEIGHT :: 64
IMPACT_FRAME_COUNT :: 13
IMPACT_ANIMATION_FPS :: 24.0
IMPACT_LIFETIME :: f32(IMPACT_FRAME_COUNT) / IMPACT_ANIMATION_FPS

// Reduce pellet damage as the distance to the target increases.
shotgun_damage_at_distance :: proc(settings: Balance_Settings, distance: f32) -> f32 {
	damage := settings.shotgun_base_damage - distance / settings.shotgun_damage_falloff_distance
	if damage < settings.shotgun_min_damage {
		return settings.shotgun_min_damage
	}
	return damage
}

// Fire the shotgun spread and apply its movement recoil.
fire_shotgun :: proc(game: ^Game, shotgun_anchor, mouse_position: rl.Vector2) {
	// Fire six projectiles in a spread toward the cursor when clicked.
	if game.weapon_mode == .SHOTGUN && rl.IsMouseButtonPressed(.LEFT) {
		if fire_shotgun_burst(game, shotgun_anchor, mouse_position) {
			rl.PlaySound(game.shotgun_sound)
		}
	}
}

// Spend one shell, apply recoil, and create the spread of pellet projectiles.
fire_shotgun_burst :: proc(game: ^Game, shotgun_anchor, mouse_position: rl.Vector2) -> bool {
	// Ignore empty shots or a cursor exactly on the player.
	if game.weapon_mode != .SHOTGUN || game.shotgun_ammo <= 0 {
		return false
	}
	direction := rl.Vector2{mouse_position.x - shotgun_anchor.x, mouse_position.y - shotgun_anchor.y}
	direction_length := math.sqrt(direction.x * direction.x + direction.y * direction.y)
	if direction_length <= 0 {
		return false
	}

	game.shotgun_ammo -= 1
	trigger_screen_shake(game, 5)
	direction.x /= direction_length
	direction.y /= direction_length
	game.player.velocity.x -= direction.x * game.balance.shotgun_recoil_speed
	game.player.velocity.y -= direction.y * game.balance.shotgun_recoil_speed
	aim_angle := math.atan2(direction.y, direction.x)
	spread := math.to_radians(game.balance.shotgun_spread_degrees)

	for pellet_index in 0..<game.balance.shotgun_pellet_count {
		spread_fraction := f32(pellet_index) / f32(game.balance.shotgun_pellet_count - 1) - 0.5
		pellet_angle := aim_angle + spread_fraction * spread
		pellet_direction := rl.Vector2{math.cos(pellet_angle), math.sin(pellet_angle)}
		append(&game.projectiles, Projectile{
			position = rl.Vector2{
				shotgun_anchor.x + pellet_direction.x * 42,
				shotgun_anchor.y + pellet_direction.y * 42,
			},
			velocity = rl.Vector2{
				pellet_direction.x * game.balance.shotgun_projectile_speed,
				pellet_direction.y * game.balance.shotgun_projectile_speed,
			},
			radius = PROJECTILE_RADIUS,
		})
	}
	return true
}

// Move pellets through one-way platforms, stop them on walls or hits, and expire impacts.
update_projectiles :: proc(game: ^Game, delta_time: f32) {
	// Move projectiles, stopping them at walls or enemies.
	for projectile_index := len(game.projectiles) - 1; projectile_index >= 0; projectile_index -= 1 {
		projectile := &game.projectiles[projectile_index]
		movement := rl.Vector2{
			projectile.velocity.x * delta_time,
			projectile.velocity.y * delta_time,
		}
		movement_distance := math.sqrt(movement.x * movement.x + movement.y * movement.y)
		step_count := int(math.ceil(movement_distance / (projectile.radius * 2)))
		if step_count < 1 {
			step_count = 1
		}

		remove_projectile :=
			false
		hit_wall := false

		// Small movement steps prevent fast pellets tunneling through walls.
		// Substeps keep fast projectiles from skipping through thin walls.
		for step_index in 0..<step_count {
			projectile.position.x += movement.x / f32(step_count)
			projectile.position.y += movement.y / f32(step_count)

			for wall in game.walls {
				wall_rect := rl.Rectangle{
					wall.position.x,
					wall.position.y,
					wall.size.x,
					wall.size.y,
				}
				if rl.CheckCollisionCircleRec(projectile.position, projectile.radius, wall_rect) {
					append(&game.impacts, Impact_Effect{position = projectile.position})
					rl.PlaySound(game.bullet_hit_sound)
					trigger_screen_shake(game, 3)
					remove_projectile = true
					hit_wall = true
					break
				}
			}

			if hit_wall {
				break
			}

			if projectile.position.x < 0 ||
			   projectile.position.x > game.level_size.x ||
			   projectile.position.y < 0 ||
			   projectile.position.y > game.level_size.y {
				remove_projectile = true
				break
			}
		}

		// Check enemies only if a wall or level edge did not already stop the pellet.
		enemy_index := 0
		for enemy_index < len(game.enemies) && !remove_projectile {
			enemy := &game.enemies[enemy_index]
			if enemy.state == .DEAD {
				enemy_index += 1
				continue
			}
			enemy_dimensions := enemy_size(enemy^)
			hit_enemy :=
				projectile.position.x + projectile.radius >= enemy.position.x &&
				projectile.position.x - projectile.radius <= enemy.position.x + enemy_dimensions.x &&
				projectile.position.y + projectile.radius >= enemy.position.y &&
				projectile.position.y - projectile.radius <= enemy.position.y + enemy_dimensions.y

			if hit_enemy {
				player_center := rl.Vector2{
					game.player.position.x + f32(PLAYER_WIDTH) / 2,
					game.player.position.y + f32(PLAYER_HEIGHT) / 2,
				}
				enemy_center := rl.Vector2{
					enemy.position.x + enemy_dimensions.x / 2,
					enemy.position.y + enemy_dimensions.y / 2,
				}
				distance_x := player_center.x - enemy_center.x
				distance_y := player_center.y - enemy_center.y
				distance := math.sqrt(distance_x * distance_x + distance_y * distance_y)
				damage_enemy(
					game,
					enemy,
					shotgun_damage_at_distance(game.balance, distance),
					projectile.velocity.x,
				)
				rl.PlaySound(game.bullet_hit_sound)
				trigger_screen_shake(game, 2)
				remove_projectile = true
			} else {
				enemy_index += 1
			}
		}

		// The boss uses its own large hurtbox after ordinary enemies are checked.
		if !remove_projectile && game.boss.active && game.boss.health > 0 &&
		   rl.CheckCollisionCircleRec(
			   projectile.position,
			   projectile.radius,
			   boss_hurtbox(game.boss),
		   ) {
			damage_boss(game, &game.boss, FIRE_DEMON_SHOTGUN_DAMAGE, projectile.velocity.x)
			rl.PlaySound(game.bullet_hit_sound)
			trigger_screen_shake(game, 2)
			remove_projectile = true
		}

		if remove_projectile {
			ordered_remove(&game.projectiles, projectile_index)
		}
	}

	// Advance impact animations and remove finished effects.
	for impact_index := len(game.impacts) - 1; impact_index >= 0; impact_index -= 1 {
		game.impacts[impact_index].elapsed += delta_time
		if game.impacts[impact_index].elapsed >= IMPACT_LIFETIME {
			ordered_remove(&game.impacts, impact_index)
		}
	}
}

// Guide each orb for one second, then let its current velocity carry it straight.
steer_sorcerer_orb :: proc(orb: ^Sorcerer_Orb, target: rl.Vector2, delta_time: f32) {
	// After homing expires, leave velocity unchanged so the orb flies straight.
	if orb.homing_time <= 0 {
		return
	}
	direction := rl.Vector2{target.x - orb.position.x, target.y - orb.position.y}
	direction_length := math.sqrt(direction.x * direction.x + direction.y * direction.y)
	if direction_length > 0 {
		orb.velocity = rl.Vector2{
			direction.x / direction_length * orb.speed,
			direction.y / direction_length * orb.speed,
		}
	}
	orb.homing_time = max(0, orb.homing_time - delta_time)
}

// Move orbs, steer them while homing, and remove them after collisions or timeout.
update_sorcerer_orbs :: proc(game: ^Game, delta_time: f32) {
	player_rect := rl.Rectangle{
		game.player.position.x,
		game.player.position.y,
		f32(PLAYER_WIDTH),
		f32(PLAYER_HEIGHT),
	}
	player_center := rl.Vector2{
		game.player.position.x + f32(PLAYER_WIDTH) / 2,
		game.player.position.y + f32(PLAYER_HEIGHT) / 2,
	}

	// Remove from the end so deleting one orb does not shift later indices.
	for orb_index := len(game.sorcerer_orbs) - 1; orb_index >= 0; orb_index -= 1 {
		orb := &game.sorcerer_orbs[orb_index]
		orb.lifetime -= delta_time
		orb.animation_time += delta_time
		if orb.lifetime <= 0 {
			ordered_remove(&game.sorcerer_orbs, orb_index)
			continue
		}

		movement_distance := orb.speed * delta_time
		step_count := max(1, int(math.ceil(movement_distance / max(1, orb.radius))))
		step_delta := delta_time / f32(step_count)
		remove_orb := false
		for step_index in 0..<step_count {
			steer_sorcerer_orb(orb, player_center, step_delta)

			orb.position.x += orb.velocity.x * step_delta
			orb.position.y += orb.velocity.y * step_delta

			orb_rect := rl.Rectangle{
				orb.position.x - orb.radius,
				orb.position.y - orb.radius,
				orb.radius * 2,
				orb.radius * 2,
			}
			if rl.CheckCollisionRecs(orb_rect, player_rect) {
				if game.player.damage_cooldown <= 0 {
					damage_player(game, game.balance.sorcerer_orb_damage, orb.position)
					game.player.damage_cooldown = 0.6
					trigger_screen_shake(game, 4)
				}
				remove_orb = true
				break
			}

			for wall in game.walls {
				wall_rect := rl.Rectangle{
					wall.position.x,
					wall.position.y,
					wall.size.x,
					wall.size.y,
				}
				if rl.CheckCollisionCircleRec(orb.position, orb.radius, wall_rect) {
					remove_orb = true
					break
				}
			}
			if remove_orb {
				break
			}
			if orb.position.x < 0 || orb.position.x > game.level_size.x ||
			   orb.position.y < 0 || orb.position.y > game.level_size.y {
				remove_orb = true
				break
			}
		}
		if remove_orb {
			ordered_remove(&game.sorcerer_orbs, orb_index)
		}
	}
}
