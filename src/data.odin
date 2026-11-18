package sho_gun

import rl "vendor:raylib"

// Runtime player position, movement, health, and animation.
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

// Enemy AI, movement, combat, and animation state.
Enemy :: struct {
	position: rl.Vector2,
	speed:    f32,
	base_speed: f32,
	health:   f32,
	max_health: f32,
	is_dummy: bool,
	is_sorcerer: bool,
	state: Enemy_State,
	previous_state: Enemy_State,
	state_timer: f32,
	attack_cooldown: f32,
	jump_cooldown: f32,
	jump_reaction_timer: f32,
	animation_time: f32,
	animation_frame: int,
	attack_hit_applied: bool,
	hit_flash_timer: f32,
	knockback_velocity: rl.Vector2,
	velocity_y: f32,
	grounded: bool,
	drop_through_platform_y: f32,
	patrol_direction: f32,
	left_bound:  f32,
	right_bound: f32,
}

// States used by the enemy AI state machine.
Enemy_State :: enum {
	IDLE,
	PATROL,
	CHASE,
	ATTACK,
	HURT,
	DEAD
}

// Knight sprite sheets loaded once at startup.
Enemy_Animations :: struct {
	idle: rl.Texture2D,
	run: rl.Texture2D,
	attack: rl.Texture2D,
	death: rl.Texture2D,
}

// Shared projectile, impact, and platform data.
Shotgun :: struct {
	texture:       rl.Texture2D,
	angle_degrees: f32,
}

Weapon_Mode :: enum {
	SHOTGUN,
	SWORD,
}

Slash_Type :: enum {
	LIGHT,
	REGULAR,
	GROUP,
}

Swing_Direction :: enum {
	RIGHT,
	LEFT,
	UP,
	DOWN,
}

Projectile :: struct {
	position: rl.Vector2,
	velocity: rl.Vector2,
	radius:    f32,
}

Sorcerer_Orb :: struct {
	position: rl.Vector2,
	velocity: rl.Vector2,
	speed: f32,
	radius: f32,
	homing_time: f32,
	lifetime: f32,
	animation_time: f32,
}

Impact_Effect :: struct {
	position: rl.Vector2,
	elapsed:  f32,
}

Platform :: struct {
	position: rl.Vector2,
	size:     rl.Vector2,
}

// A solid, two-sided collision area painted with the LDtk wall value.
Solid_Wall :: struct {
	position: rl.Vector2,
	size:     rl.Vector2,
}

// A 16x16 atlas tile and its source coordinates in the LDtk tileset.
Level_Tile :: struct {
	position: rl.Vector2,
	source: rl.Vector2,
	flip_flags: int,
}

Level_Background :: struct {
	source: rl.Rectangle,
	destination: rl.Rectangle,
}

Game_State :: enum {
	TITLE,
	TUTORIAL,
	PLAYING,
	PAUSED,
}

// Central runtime data shared by update and rendering systems.
Game :: struct {
	state:     Game_State,
	menu_selection: int,
	assets_loaded: bool,
	shake_timer: f32,
	shake_strength: f32,
	camera_shake_offset: rl.Vector2,
	player:    Player,
	player_texture: rl.Texture2D,
	armed_player_texture: rl.Texture2D,
	shotgun:   Shotgun,
	weapon_mode: Weapon_Mode,
	enemy_animations: Enemy_Animations,
	sorcerer_texture: rl.Texture2D,
	sorcerer_orb_texture: rl.Texture2D,
	light_slash_texture: rl.Texture2D,
	regular_slash_texture: rl.Texture2D,
	group_slash_texture: rl.Texture2D,
	dummy_texture: rl.Texture2D,
	slash_type: Slash_Type,
	swing_direction: Swing_Direction,
	sword_attack_active: bool,
	sword_attack_elapsed: f32,
	sword_attack_aim_direction: rl.Vector2,
	sword_attack_angle: f32,
	slash_effect_triggered: bool,
	slash_effect_elapsed: f32,
	slash_effect_active: bool,
	slash_effect_position: rl.Vector2,
	slash_effect_angle: f32,
	sword_attack_cooldown: f32,
	left_click_hold_time: f32,
	left_click_pending: bool,
	group_slash_held: bool,
	impact_texture: rl.Texture2D,
	level_background_texture: rl.Texture2D,
	level_background: Level_Background,
	level_size: rl.Vector2,
	background_tileset: rl.Texture2D,
	level_tileset: rl.Texture2D,
	background_tiles: [dynamic]Level_Tile,
	level_tiles: [dynamic]Level_Tile,
	player_spawn: rl.Vector2,
	dummy_spawn: rl.Vector2,
	enemy_spawn_points: [dynamic]rl.Vector2,
	sorcerer_spawn_points: [dynamic]rl.Vector2,
	projectiles: [dynamic]Projectile,
	sorcerer_orbs: [dynamic]Sorcerer_Orb,
	impacts:   [dynamic]Impact_Effect,
	enemies:   [dynamic]Enemy,
	walls: [dynamic]Solid_Wall,
	platforms: [dynamic]Platform,
}
