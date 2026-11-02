package sho_gun

import rl "vendor:raylib"

Player :: struct {
	position: rl.Vector2,
	speed:    f32,
	health:   int,
	velocity: rl.Vector2,
	grounded: bool,
	damage_cooldown: f32,
	facing_left: bool,
	animation_time: f32,
	jump_start_timer: f32,
	animation_row: int,
	animation_frame: int,
}

Enemy :: struct {
	position: rl.Vector2,
	speed:    f32,
	base_speed: f32,
	health:   f32,
	max_health: f32,
	patrol_direction: f32,
	left_bound:  f32,
	right_bound: f32,
}

Shotgun :: struct {
	texture:       rl.Texture2D,
	angle_degrees: f32,
}

Projectile :: struct {
	position: rl.Vector2,
	velocity: rl.Vector2,
	radius:    f32,
}

Impact_Effect :: struct {
	position: rl.Vector2,
	elapsed:  f32,
}

Platform :: struct {
	position: rl.Vector2,
	size:     rl.Vector2,
}

Game_State :: enum {
	TITLE,
	TUTORIAL,
	PLAYING,
	PAUSED,
}

Game :: struct {
	state:     Game_State,
	menu_selection: int,
	assets_loaded: bool,
	shake_timer: f32,
	shake_strength: f32,
	camera_shake_offset: rl.Vector2,
	player:    Player,
	player_texture: rl.Texture2D,
	shotgun:   Shotgun,
	impact_texture: rl.Texture2D,
	projectiles: [dynamic]Projectile,
	impacts:   [dynamic]Impact_Effect,
	enemies:   [dynamic]Enemy,
	platforms: [dynamic]Platform,
}
