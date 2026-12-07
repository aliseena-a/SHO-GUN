package sho_gun

import math "core:math"
import rl "vendor:raylib"

// various constants for the Fire Demon boss, based on the Ember With_FX animation guide.
FIRE_DEMON_HEALTH :: 100.0
FIRE_DEMON_SWORD_DAMAGE :: 1.0
FIRE_DEMON_SHOTGUN_DAMAGE :: 1.0
FIRE_DEMON_ATTACK_DAMAGE :: 1
FIRE_DEMON_HIT_FLASH_DURATION :: 0.12
FIRE_DEMON_SCALE :: 1.5
FIRE_DEMON_BODY_WIDTH :: 72.0 * FIRE_DEMON_SCALE
FIRE_DEMON_BODY_HEIGHT :: 78.0 * FIRE_DEMON_SCALE
FIRE_DEMON_WALK_SPEED :: 74.0
FIRE_DEMON_RUN_SPEED :: 193.0
FIRE_DEMON_RUN_DISTANCE :: 150.0
FIRE_DEMON_ATTACK_RANGE :: 135.0
FIRE_DEMON_ATTACK_COOLDOWN :: 0.05
FIRE_DEMON_HURT_RECOVERY :: 0.75
FIRE_DEMON_ATTACK_LUNGE_SPEED :: 200.0
FIRE_DEMON_KNOCKBACK_SPEED :: 55.0
FIRE_DEMON_KNOCKBACK_DAMPING :: 8.0
FIRE_DEMON_HIT_STOP_DURATION :: 0.06
FIRE_DEMON_FEET_X :: 59.0 * FIRE_DEMON_SCALE
FIRE_DEMON_FEET_Y :: 108.0 * FIRE_DEMON_SCALE

// Frame durations and hitboxes follow the Ember With_FX animation guide.
FIRE_DEMON_IDLE_TIMES: [10]f32 = [10]f32{
	0.160, 0.150, 0.140, 0.140, 0.150, 0.160, 0.150, 0.140, 0.140, 0.150,
}
FIRE_DEMON_WALK_TIMES: [10]f32 = [10]f32{
	0.110, 0.110, 0.110, 0.110, 0.110, 0.110, 0.110, 0.110, 0.110, 0.110,
}
FIRE_DEMON_IDLE_TO_RUN_TIMES: [4]f32 = [4]f32{0.120, 0.110, 0.100, 0.090}
FIRE_DEMON_RUN_TIMES: [8]f32 = [8]f32{
	0.090, 0.090, 0.090, 0.090, 0.090, 0.090, 0.090, 0.090,
}
FIRE_DEMON_RUN_TO_IDLE_TIMES: [5]f32 = [5]f32{0.080, 0.090, 0.110, 0.130, 0.150}
FIRE_DEMON_ATTACK_TIMES: [16]f32 = [16]f32{
	0.090, 0.100, 0.100, 0.120, 0.160, 0.070, 0.050, 0.100,
	0.070, 0.070, 0.090, 0.080, 0.090, 0.110, 0.130, 0.160,
}
FIRE_DEMON_ATTACK2_TIMES: [14]f32 = [14]f32{
	0.070, 0.070, 0.070, 0.050, 0.100, 0.070, 0.070,
	0.070, 0.090, 0.100, 0.110, 0.120, 0.130, 0.140,
}
FIRE_DEMON_TAUNT_TIMES: [16]f32 = [16]f32{
	0.110, 0.130, 0.160, 0.100, 0.100, 0.110, 0.160, 0.160,
	0.160, 0.120, 0.110, 0.120, 0.130, 0.140, 0.150, 0.150,
}
FIRE_DEMON_HURT_TIMES: [7]f32 = [7]f32{0.040, 0.080, 0.080, 0.090, 0.100, 0.110, 0.120}
FIRE_DEMON_DEATH_TIMES: [26]f32 = [26]f32{
	0.080, 0.100, 0.100, 0.110, 0.080, 0.070, 0.080, 0.110, 0.090,
	0.120, 0.100, 0.090, 0.090, 0.100, 0.090, 0.100, 0.110, 0.120,
	0.140, 0.090, 0.090, 0.100, 0.110, 0.120, 0.110, 0.900,
}

FIRE_DEMON_ATTACK_CANCEL_START :: 1.020
FIRE_DEMON_ATTACK_CANCEL_END :: 1.300
FIRE_DEMON_ATTACK_COMBO_TIME :: 1.190
FIRE_DEMON_ATTACK2_CANCEL_START :: 0.760
FIRE_DEMON_ATTACK2_CANCEL_END :: 1.120

// Select the authored frame-time table for the requested animation.
boss_frame_times :: proc(animation: Boss_Animation) -> []f32 {
	switch animation {
	case .IDLE:
		return FIRE_DEMON_IDLE_TIMES[:]
	case .WALK:
		return FIRE_DEMON_WALK_TIMES[:]
	case .IDLE_TO_RUN:
		return FIRE_DEMON_IDLE_TO_RUN_TIMES[:]
	case .RUN:
		return FIRE_DEMON_RUN_TIMES[:]
	case .RUN_TO_IDLE:
		return FIRE_DEMON_RUN_TO_IDLE_TIMES[:]
	case .ATTACK:
		return FIRE_DEMON_ATTACK_TIMES[:]
	case .ATTACK2:
		return FIRE_DEMON_ATTACK2_TIMES[:]
	case .TAUNT:
		return FIRE_DEMON_TAUNT_TIMES[:]
	case .HURT:
		return FIRE_DEMON_HURT_TIMES[:]
	case .DEATH:
		return FIRE_DEMON_DEATH_TIMES[:]
	}
	return FIRE_DEMON_IDLE_TIMES[:]
}

// Sum the animation's frame times to get the full one-shot or loop length.
boss_animation_duration :: proc(animation: Boss_Animation) -> f32 {
	duration := f32(0)
	for frame_time in boss_frame_times(animation) {
		duration += frame_time
	}
	return duration
}

// Resolve a frame by its authored duration instead of assuming a fixed frame rate.
boss_animation_frame :: proc(animation: Boss_Animation, elapsed: f32) -> int {
	times := boss_frame_times(animation)
	time := max(0, elapsed)
	if animation == .IDLE || animation == .WALK || animation == .RUN {
		duration := boss_animation_duration(animation)
		for time >= duration {
			time -= duration
		}
	}
	for frame_time, frame in times {
		if time < frame_time {
			return frame
		}
		time -= frame_time
	}
	return len(times) - 1
}

// Sum the authored frame times before a chosen frame.
boss_frame_start :: proc(animation: Boss_Animation, frame: int) -> f32 {
	time := f32(0)
	times := boss_frame_times(animation)
	for index in 0..<frame {
		time += times[index]
	}
	return time
}

// Convert a guide hitbox from cell coordinates to world coordinates.
boss_hitbox :: proc(animation: Boss_Animation, frame: int, facing_left: bool, feet: rl.Vector2) -> rl.Rectangle {
	cell_box: rl.Rectangle
	// Each attack only has a hitbox during its authored active frames.
	if animation == .ATTACK {
		switch frame {
		case 6:
			cell_box = rl.Rectangle{84, 23, 46, 78}
		case 7:
			cell_box = rl.Rectangle{84, 23, 60, 78}
		case 8:
			cell_box = rl.Rectangle{84, 23, 54, 78}
		}
	} else if animation == .ATTACK2 {
		switch frame {
		case 3:
			cell_box = rl.Rectangle{84, 26, 55, 75}
		case 4:
			cell_box = rl.Rectangle{84, 13, 55, 88}
		case 5:
			cell_box = rl.Rectangle{84, 19, 55, 82}
		}
	}
	// An empty box means this animation frame cannot hit the player.
	if cell_box.width == 0 {
		return {}
	}
	cell_box.x *= FIRE_DEMON_SCALE
	cell_box.y *= FIRE_DEMON_SCALE
	cell_box.width *= FIRE_DEMON_SCALE
	cell_box.height *= FIRE_DEMON_SCALE
	// Wider attack cells stay aligned to the feet when flipped.
	x := feet.x + cell_box.x - FIRE_DEMON_FEET_X
	if facing_left {
		x = feet.x - (cell_box.x + cell_box.width - FIRE_DEMON_FEET_X)
	}
	return rl.Rectangle{
		x,
		feet.y + cell_box.y - FIRE_DEMON_FEET_Y,
		cell_box.width,
		cell_box.height,
	}
}

boss_hurtbox :: proc(boss: Boss) -> rl.Rectangle {
	return rl.Rectangle{
		boss.position.x - FIRE_DEMON_BODY_WIDTH / 2,
		boss.position.y - FIRE_DEMON_BODY_HEIGHT,
		FIRE_DEMON_BODY_WIDTH,
		FIRE_DEMON_BODY_HEIGHT,
	}
}

// Reset per-attack flags whenever a new attack animation starts.
boss_start_animation :: proc(boss: ^Boss, animation: Boss_Animation) {
	boss.animation = animation
	boss.animation_elapsed = 0
	if animation == .ATTACK || animation == .ATTACK2 {
		boss.attack_hit_applied = false
		boss.attack_cancel_checked = false
	}
}

// Apply damage, hit feedback, knockback, and the matching hurt or death animation.
damage_boss :: proc(game: ^Game, boss: ^Boss, damage, attack_direction_x: f32) {
	if !boss.active || boss.health <= 0 || damage <= 0 {
		return
	}
	rl.PlaySound(game.enemy_hit_sound)
	boss.health = max(0, boss.health - damage)
	boss.hit_flash_timer = FIRE_DEMON_HIT_FLASH_DURATION
	if math.abs(attack_direction_x) > 0.01 {
		if attack_direction_x > 0 {
			boss.knockback_velocity = FIRE_DEMON_KNOCKBACK_SPEED
		} else {
			boss.knockback_velocity = -FIRE_DEMON_KNOCKBACK_SPEED
		}
	} else {
		boss.knockback_velocity = FIRE_DEMON_KNOCKBACK_SPEED
		if boss.facing_left {
			boss.knockback_velocity = -FIRE_DEMON_KNOCKBACK_SPEED
		}
	}
	if boss.health <= 0 {
		boss_start_animation(boss, .DEATH)
	} else if boss.animation != .ATTACK &&
	          boss.animation != .ATTACK2 &&
	          boss.animation != .HURT &&
	          boss.hurt_reaction_cooldown <= 0 {
		boss_start_animation(boss, .HURT)
		boss.hurt_reaction_cooldown = FIRE_DEMON_HURT_RECOVERY
	}	
}

boss_player_in_range :: proc(boss: Boss, player: Player) -> bool {
	player_center_x := player.position.x + f32(PLAYER_WIDTH) / 2
	return math.abs(player_center_x - boss.position.x) <= FIRE_DEMON_ATTACK_RANGE
}

// Apply at most one hit for each attack and respect the player's damage cooldown.
boss_apply_attack_hit :: proc(game: ^Game, boss: ^Boss, frame: int) {
	if boss.attack_hit_applied || game.player.damage_cooldown > 0 {
		return
	}
	hitbox := boss_hitbox(boss.animation, frame, boss.facing_left, boss.position)
	player_rect := rl.Rectangle{
		game.player.position.x,
		game.player.position.y,
		f32(PLAYER_WIDTH),
		f32(PLAYER_HEIGHT),
	}
	if !rl.CheckCollisionRecs(hitbox, player_rect) {
		return
	}
	damage_player(game, FIRE_DEMON_ATTACK_DAMAGE, boss.position)
	game.player.damage_cooldown = 0.6
	boss.attack_hit_applied = true
}

// Check each active hitbox frame so a long frame cannot skip the impact.
boss_resolve_attack_hits :: proc(game: ^Game, boss: ^Boss, previous_time, current_time: f32) {
	// Attack and Attack2 have different active frames and impact moments.
	first_frame, last_frame := 3, 5
	impact_frame := 4
	if boss.animation == .ATTACK {
		first_frame, last_frame = 6, 8
		impact_frame = 7
	}
	times := boss_frame_times(boss.animation)
	impact_time := boss_frame_start(boss.animation, impact_frame)
	if previous_time < impact_time && current_time >= impact_time {
		trigger_screen_shake(game, 2.5)
		game.hit_stop_timer = max(game.hit_stop_timer, FIRE_DEMON_HIT_STOP_DURATION)
	}
	for frame in first_frame..<(last_frame + 1) {
		frame_start := boss_frame_start(boss.animation, frame)
		frame_end := frame_start + times[frame]
		if previous_time < frame_end && current_time >= frame_start {
			boss_apply_attack_hit(game, boss, frame)
			if boss.attack_hit_applied {
				return
			}
		}
	}
}

// Move the boss only for the portion of the update spent on active attack frames.
boss_apply_attack_lunge :: proc(game: ^Game, boss: ^Boss, previous_time, current_time: f32) {
	first_frame, last_frame := 3, 5
	if boss.animation == .ATTACK {
		first_frame, last_frame = 6, 8
	}
	times := boss_frame_times(boss.animation)
	direction := f32(1)
	// Face the lunge toward the player.
	if boss.facing_left {
		direction = -1
	}
	for frame in first_frame..<(last_frame + 1) {
		frame_start := boss_frame_start(boss.animation, frame)
		frame_end := frame_start + times[frame]
		active_time := min(current_time, frame_end) - max(previous_time, frame_start)
		if active_time > 0 {
			boss_move_horizontal(
				game,
				boss,
				direction * FIRE_DEMON_ATTACK_LUNGE_SPEED * active_time,
			)
		}
	}
}

boss_player_rect :: proc(game: Game) -> rl.Rectangle {
	return rl.Rectangle{
		game.player.position.x,
		game.player.position.y,
		f32(PLAYER_WIDTH),
		f32(PLAYER_HEIGHT),
	}
}

// Clamp movement against the level edges, walls, and player; report blocked movement.
boss_move_horizontal :: proc(game: ^Game, boss: ^Boss, delta_x: f32) -> bool {
	if delta_x == 0 {
		return false
	}
	next_x := boss.position.x + delta_x
	blocked := false
	if game.level_size.x > 0 {
		min_x := f32(FIRE_DEMON_BODY_WIDTH / 2)
		max_x := max(min_x, game.level_size.x - min_x)
		next_x = clamp(next_x, min_x, max_x)
		blocked = next_x != boss.position.x + delta_x
	}

	for wall in game.walls {
		wall_box := rl.Rectangle{wall.position.x, wall.position.y, wall.size.x, wall.size.y}
		next_box := rl.Rectangle{
			next_x - FIRE_DEMON_BODY_WIDTH / 2,
			boss.position.y - FIRE_DEMON_BODY_HEIGHT,
			FIRE_DEMON_BODY_WIDTH,
			FIRE_DEMON_BODY_HEIGHT,
		}
		if rl.CheckCollisionRecs(next_box, wall_box) {
			if delta_x > 0 {
				next_x = wall.position.x - FIRE_DEMON_BODY_WIDTH / 2
			} else {
				next_x = wall.position.x + wall.size.x + FIRE_DEMON_BODY_WIDTH / 2
			}
			blocked = true
		}
	}

	next_box := rl.Rectangle{
		next_x - FIRE_DEMON_BODY_WIDTH / 2,
		boss.position.y - FIRE_DEMON_BODY_HEIGHT,
		FIRE_DEMON_BODY_WIDTH,
		FIRE_DEMON_BODY_HEIGHT,
	}
	player_box := boss_player_rect(game^)
	if rl.CheckCollisionRecs(next_box, player_box) {
		if delta_x > 0 {
			next_x = player_box.x - FIRE_DEMON_BODY_WIDTH / 2
		} else {
			next_x = player_box.x + player_box.width + FIRE_DEMON_BODY_WIDTH / 2
		}
		blocked = true
	}
	if game.level_size.x > 0 {
		min_x := f32(FIRE_DEMON_BODY_WIDTH / 2)
		max_x := max(min_x, game.level_size.x - min_x)
		boss.position.x = clamp(next_x, min_x, max_x)
	} else {
		boss.position.x = next_x
	}
	return blocked
}

// Move toward the player along the horizontal axis.
boss_move :: proc(game: ^Game, boss: ^Boss, distance_x, speed, delta_time: f32) {
	direction := f32(1)
	if distance_x < 0 {
		direction = -1
	}
	boss_move_horizontal(game, boss, direction * speed * delta_time)
}

// Apply knockback and gravity, then resolve landings against walls and platforms.
boss_update_physics :: proc(game: ^Game, boss: ^Boss, delta_time: f32) {
	// Skip physics until a real level has supplied usable world bounds.
	if game.level_size.x <= 0 || game.level_size.y <= 0 {
		return
	}

	if boss.knockback_velocity != 0 {
		blocked := boss_move_horizontal(game, boss, boss.knockback_velocity * delta_time)
		if blocked {
			boss.knockback_velocity = 0
		} else {
			boss.knockback_velocity *= max(0, 1 - FIRE_DEMON_KNOCKBACK_DAMPING * delta_time)
		}
	}

	previous_y := boss.position.y
	boss.velocity_y += GRAVITY * delta_time
	boss.position.y += boss.velocity_y * delta_time
	boss.grounded = false

	// Walls block the boss from both above and below.
	for wall in game.walls {
		overlaps_x :=
			boss.position.x + FIRE_DEMON_BODY_WIDTH / 2 > wall.position.x &&
			boss.position.x - FIRE_DEMON_BODY_WIDTH / 2 < wall.position.x + wall.size.x
		if !overlaps_x {
			continue
		}
		wall_bottom := wall.position.y + wall.size.y
		if boss.velocity_y > 0 && previous_y <= wall.position.y && boss.position.y >= wall.position.y {
			boss.position.y = wall.position.y
			boss.velocity_y = 0
			boss.grounded = true
		} else if boss.velocity_y < 0 &&
		          previous_y - FIRE_DEMON_BODY_HEIGHT >= wall_bottom &&
		          boss.position.y - FIRE_DEMON_BODY_HEIGHT <= wall_bottom {
			boss.position.y = wall_bottom + FIRE_DEMON_BODY_HEIGHT
			boss.velocity_y = 0
		}
	}

	// Platforms only catch the boss when it is falling onto their top.
	for platform in game.platforms {
		overlaps_x :=
			boss.position.x + FIRE_DEMON_BODY_WIDTH / 2 > platform.position.x &&
			boss.position.x - FIRE_DEMON_BODY_WIDTH / 2 < platform.position.x + platform.size.x
		if overlaps_x && boss.velocity_y >= 0 &&
		   previous_y <= platform.position.y && boss.position.y >= platform.position.y {
			boss.position.y = platform.position.y
			boss.velocity_y = 0
			boss.grounded = true
		}
	}

	if boss.position.y > game.level_size.y {
		boss.position.y = game.level_size.y
		boss.velocity_y = 0
		boss.grounded = true
	}
}

// Send each one-shot animation to the next appropriate boss state.
boss_finish_animation :: proc(boss: ^Boss) {
	#partial switch boss.animation {
	case .IDLE_TO_RUN:
		boss_start_animation(boss, .RUN)
	case .RUN_TO_IDLE, .TAUNT, .HURT:
		boss_start_animation(boss, .IDLE)
	case .ATTACK, .ATTACK2:
		boss.attack_cooldown = FIRE_DEMON_ATTACK_COOLDOWN
		boss_start_animation(boss, .IDLE)
	case:
	}
}

// Run the Ember form's taunt, chase, attack combo, hurt, and death states.
update_boss :: proc(game: ^Game, delta_time: f32) {
	boss := &game.boss
	// An absent boss needs no simulation.
	if !boss.active {
		return
	}
	boss.hit_flash_timer = max(0, boss.hit_flash_timer - delta_time)
	boss.attack_cooldown = max(0, boss.attack_cooldown - delta_time)
	boss.hurt_reaction_cooldown = max(0, boss.hurt_reaction_cooldown - delta_time)
	boss_update_physics(game, boss, delta_time)

	// Keep the death animation running after the boss can no longer fight.
	if boss.health <= 0 {
		boss.animation_elapsed = min(
			boss.animation_elapsed + delta_time,
			boss_animation_duration(.DEATH),
		)
		return
	}

	// These animations temporarily take control away from normal AI decisions.
	if boss.animation == .TAUNT || boss.animation == .HURT ||
	   boss.animation == .IDLE_TO_RUN || boss.animation == .RUN_TO_IDLE {
		boss.animation_elapsed += delta_time
		if boss.animation_elapsed >= boss_animation_duration(boss.animation) {
			boss_finish_animation(boss)
		}
		return
	}

	// Advance attacks by elapsed time so hit frames and combo windows stay aligned.
	if boss.animation == .ATTACK || boss.animation == .ATTACK2 {
		previous_time := boss.animation_elapsed
		current_time := min(
			previous_time + delta_time,
			boss_animation_duration(boss.animation),
		)
		boss.animation_elapsed = current_time
		boss_apply_attack_lunge(game, boss, previous_time, current_time)
		boss_resolve_attack_hits(game, boss, previous_time, current_time)
		if boss.animation == .ATTACK {
			if current_time >= FIRE_DEMON_ATTACK_CANCEL_START &&
			   previous_time < FIRE_DEMON_ATTACK_CANCEL_END {
				boss.attack_cancel_checked = true
				if !boss_player_in_range(boss^, game.player) {
					boss.attack_cooldown = FIRE_DEMON_ATTACK_COOLDOWN
					boss_start_animation(boss, .IDLE)
					return
				}
			}
			if current_time >= FIRE_DEMON_ATTACK_CANCEL_START {
				boss.attack_cancel_checked = true
			}
			if boss.attack_cancel_checked &&
			   previous_time < FIRE_DEMON_ATTACK_CANCEL_END &&
			   current_time >= FIRE_DEMON_ATTACK_COMBO_TIME &&
			   boss_player_in_range(boss^, game.player) {
				// Outside an attack, choose whether to approach, run, or start a combo.
				player_center_x := game.player.position.x + f32(PLAYER_WIDTH) / 2
				boss.facing_left = player_center_x < boss.position.x
				boss_start_animation(boss, .ATTACK2)
				return
			}
		} else {
			if current_time >= FIRE_DEMON_ATTACK2_CANCEL_START &&
			   previous_time < FIRE_DEMON_ATTACK2_CANCEL_END {
				boss.attack_cancel_checked = true
				if !boss_player_in_range(boss^, game.player) {
					boss.attack_cooldown = FIRE_DEMON_ATTACK_COOLDOWN
					boss_start_animation(boss, .IDLE)
					return
				}
			}
			if current_time >= FIRE_DEMON_ATTACK2_CANCEL_START {
				boss.attack_cancel_checked = true
			}
			if boss.attack_cancel_checked &&
			   previous_time < FIRE_DEMON_ATTACK2_CANCEL_END &&
			   current_time >= FIRE_DEMON_ATTACK2_CANCEL_START &&
			   boss_player_in_range(boss^, game.player) {
				player_center_x := game.player.position.x + f32(PLAYER_WIDTH) / 2
				boss.facing_left = player_center_x < boss.position.x
				boss_start_animation(boss, .ATTACK)
				return
			}
		}
		if current_time >= boss_animation_duration(boss.animation) {
			boss_finish_animation(boss)
		}
		return
	}

	player_center_x := game.player.position.x + f32(PLAYER_WIDTH) / 2
	distance_x := player_center_x - boss.position.x
	boss.facing_left = distance_x < 0
	distance := math.abs(distance_x)
	if distance <= FIRE_DEMON_ATTACK_RANGE {
		if boss.attack_cooldown <= 0 {
			boss_start_animation(boss, .ATTACK)
		} else if boss.animation == .RUN {
			boss_start_animation(boss, .RUN_TO_IDLE)
		} else if boss.animation != .RUN_TO_IDLE {
			boss_start_animation(boss, .IDLE)
		}
		return
	}

	if distance > FIRE_DEMON_RUN_DISTANCE {
		#partial switch boss.animation {
		case .IDLE, .WALK:
			boss_start_animation(boss, .IDLE_TO_RUN)
		case .RUN:
			boss.animation_elapsed += delta_time
			boss_move(game, boss, distance_x, FIRE_DEMON_RUN_SPEED, delta_time)
		case:
		}
	} else {
		if boss.animation == .RUN {
			boss_start_animation(boss, .RUN_TO_IDLE)
			return
		}
		if boss.animation == .RUN_TO_IDLE {
			return
		}
		if boss.animation != .WALK {
			boss_start_animation(boss, .WALK)
		}
		boss.animation_elapsed += delta_time
		boss_move(game, boss, distance_x, FIRE_DEMON_WALK_SPEED, delta_time)
	}
}
