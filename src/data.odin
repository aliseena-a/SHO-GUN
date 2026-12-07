package sho_gun

import rl "vendor:raylib"

// Runtime player position, movement, health, and animation.
// Position and movement values use the top-left corner of the player's collider.
Player :: struct {
	position: rl.Vector2,
	speed:    f32,
	health:   int,
	velocity: rl.Vector2,
	grounded: bool,
	dropping_through_platform: bool,
	drop_through_platform_y: f32,
	damage_cooldown: f32,
	hit_flash_timer: f32,
	facing_left: bool,
	animation_time: f32,
	jump_start_timer: f32,
	animation_row: int,
	animation_frame: int,
}

// Enemy AI, movement, combat, and animation state.
// One shared structure stores the state used by Knight, Sorcerer, and Gollux.
Enemy :: struct {
	position: rl.Vector2,
	speed:    f32,
	base_speed: f32,
	health:   f32,
	max_health: f32,
	is_sorcerer: bool,
	is_gollux: bool,
	state: Enemy_State,
	previous_state: Enemy_State,
	state_timer: f32,
	attack_cooldown: f32,
	jump_cooldown: f32,
	jump_reaction_timer: f32,
	animation_time: f32,
	animation_frame: int,
	attack_hit_applied: bool,
	attack_followup_hit_applied: bool,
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

Gollux_Animations :: struct {
	idle: rl.Texture2D,
	move: rl.Texture2D,
	attack: rl.Texture2D,
	hit: rl.Texture2D,
}

Boss_Animation :: enum {
	IDLE,
	WALK,
	IDLE_TO_RUN,
	RUN,
	RUN_TO_IDLE,
	ATTACK,
	ATTACK2,
	TAUNT,
	HURT,
	DEATH,
}

Boss_Animations :: struct {
	idle: rl.Texture2D,
	walk: rl.Texture2D,
	idle_to_run: rl.Texture2D,
	run: rl.Texture2D,
	run_to_idle: rl.Texture2D,
	attack: rl.Texture2D,
	attack2: rl.Texture2D,
	taunt: rl.Texture2D,
	hurt: rl.Texture2D,
	death: rl.Texture2D,
}

// Boss timers record progress through frame-timed animation and combat states.
Boss :: struct {
	position: rl.Vector2,
	velocity_y: f32,
	knockback_velocity: f32,
	health: f32,
	active: bool,
	grounded: bool,
	facing_left: bool,
	animation: Boss_Animation,
	animation_elapsed: f32,
	attack_cooldown: f32,
	hurt_reaction_cooldown: f32,
	attack_hit_applied: bool,
	attack_cancel_checked: bool,
	hit_flash_timer: f32,
}

// Shared projectile, impact, and platform data.
Shotgun :: struct {
	texture:       rl.Texture2D,
	angle_degrees: f32,
}

Ammo_Pickup :: struct {
	position: rl.Vector2,
	size: rl.Vector2,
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

// Shotgun pellets and Sorcerer orbs keep separate structs because their behavior differs.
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

Spike_Hazard :: struct {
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
	texture_index: int,
}

Level_Background_Images :: struct {
	background1: rl.Texture2D,
	background2: rl.Texture2D,
	background3: rl.Texture2D,
	background4a: rl.Texture2D,
	background4b: rl.Texture2D,
}

Level_Portal :: struct {
	position: rl.Vector2,
	size: rl.Vector2,
	destination_index: int,
}

// Boss entrance fades through a black hold while the destination level loads.
Boss_Transition_Phase :: enum {
	NONE,
	FADE_OUT,
	BLACK_HOLD,
	FADE_IN,
}

Starting_Teleport_Phase :: enum {
	NONE,
	FADE_OUT,
	FADE_IN,
}

// Top-level screens and modes handled by the game loop.
Game_State :: enum {
	TITLE,
	TUTORIAL,
	PLAYING,
	PAUSED,
	GAME_OVER,
	VICTORY,
	SETTINGS,
}

// Difficulty changes the player's starting health; hard mode is one hit point.
Difficulty :: enum {
	NORMAL,
	HARD,
}

// Identifies the stream that should currently be playing.
Background_Music_Track :: enum {
	NONE,
	CAMPING,
	MAZE,
	BATTLE,
}

// Tunable gameplay values loaded from the external balance JSON.
Balance_Settings :: struct {
	player_health: int,
	player_speed: f32,
	knight_health: f32,
	knight_speed: f32,
	knight_alternate_speed: f32,
	knight_aggro_range: f32,
	knight_aggro_vertical_range: f32,
	knight_leash_range: f32,
	knight_leash_vertical_range: f32,
	knight_attack_range: f32,
	knight_jump_speed: f32,
	knight_jump_cooldown: f32,
	knight_jump_reaction_delay: f32,
	knight_drop_threshold: f32,
	knight_attack_damage: int,
	knight_attack_cooldown: f32,
	knight_spawn_idle_duration: f32,
	gollux_health: f32,
	gollux_speed: f32,
	gollux_detection_range: f32,
	gollux_attack_range: f32,
	gollux_attack_cooldown: f32,
	sorcerer_health: f32,
	sorcerer_detection_range: f32,
	sorcerer_detection_vertical_range: f32,
	sorcerer_retreat_speed: f32,
	sorcerer_startup_delay: f32,
	sorcerer_attack_cooldown: f32,
	sorcerer_orb_speed: f32,
	sorcerer_orb_radius: f32,
	sorcerer_orb_homing_duration: f32,
	sorcerer_orb_lifetime: f32,
	sorcerer_orb_damage: int,
	shotgun_pellet_count: int,
	shotgun_projectile_speed: f32,
	shotgun_recoil_speed: f32,
	shotgun_spread_degrees: f32,
	shotgun_base_damage: f32,
	shotgun_min_damage: f32,
	shotgun_damage_falloff_distance: f32,
	shotgun_starting_ammo: int,
	shotgun_max_ammo: int,
	shotgun_pickup_amount: int,
	sword_light_range: f32,
	sword_regular_range: f32,
	sword_group_range: f32,
	sword_light_damage: f32,
	sword_regular_damage: f32,
	sword_group_damage: f32,
	sword_light_cooldown: f32,
	sword_regular_cooldown: f32,
	sword_group_cooldown: f32,
	sword_hold_threshold: f32,
}

// Central runtime data shared by update and rendering systems.
Game :: struct {
	state:     Game_State,
	menu_selection: int,
	settings_menu_selection: int,
	difficulty: Difficulty,
	audio_volume: f32,
	assets_loaded: bool,
	debug_mode: bool,
	shotgun_sound: rl.Sound,
	menu_sound: rl.Sound,
	bullet_hit_sound: rl.Sound,
	enemy_hit_sound: rl.Sound,
	player_hit_sound: rl.Sound,
	sword_swing_sound: rl.Sound,
	sorcerer_cast_sound: rl.Sound,
	knight_attack_sound: rl.Sound,
	death_sound: rl.Sound,
	death_fade_active: bool,
	death_fade_timer: f32,
	victory_sound: rl.Sound,
	victory_delay_active: bool,
	victory_delay_timer: f32,
	victory_fade_active: bool,
	victory_fade_timer: f32,
	camping_music: rl.Music,
	maze_music: rl.Music,
	battle_music: rl.Music,
	background_music_track: Background_Music_Track,
	background_music_paused: bool,
	balance: Balance_Settings,
	hit_stop_timer: f32,
	shake_timer: f32,
	shake_strength: f32,
	camera_shake_offset: rl.Vector2,
	player:    Player,
	player_texture: rl.Texture2D,
	armed_player_texture: rl.Texture2D,
	shotgun:   Shotgun,
	shotgun_ammo: int,
	ammo_texture: rl.Texture2D,
	weapon_mode: Weapon_Mode,
	enemy_animations: Enemy_Animations,
	gollux_animations: Gollux_Animations,
	boss_animations: Boss_Animations,
	boss: Boss,
	sorcerer_texture: rl.Texture2D,
	sorcerer_orb_texture: rl.Texture2D,
	light_slash_texture: rl.Texture2D,
	regular_slash_texture: rl.Texture2D,
	group_slash_texture: rl.Texture2D,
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
	player_icon_texture: rl.Texture2D,
	player_health_texture: rl.Texture2D,
	key_texture: rl.Texture2D,
	key_animation_time: f32,
	key_position: rl.Vector2,
	key_size: rl.Vector2,
	key_available: bool,
	has_key: bool,
	boss_entrance_position: rl.Vector2,
	boss_entrance_size: rl.Vector2,
	boss_entrance_available: bool,
	starting_teleport_position: rl.Vector2,
	starting_teleport_size: rl.Vector2,
	starting_teleport_available: bool,
	starting_teleport_phase: Starting_Teleport_Phase,
	starting_teleport_timer: f32,
	starting_zone_position: rl.Vector2,
	starting_zone_found: bool,
	game_entry_fade_timer: f32,
	boss_location: rl.Vector2,
	boss_location_found: bool,
	boss_spawn: rl.Vector2,
	boss_spawn_found: bool,
	boss_transition_phase: Boss_Transition_Phase,
	boss_transition_timer: f32,
	health_ui_time: f32,
	health_ui_shake_timer: f32,
	health_ui_shake_strength: f32,
	health_ui_shake_offset: rl.Vector2,
	level_background_images: Level_Background_Images,
	level_background: Level_Background,
	level_size: rl.Vector2,
	level_index: int,
	background_tileset: rl.Texture2D,
	level_tileset: rl.Texture2D,
	spike_tileset: rl.Texture2D,
	background_tiles: [dynamic]Level_Tile,
	level_tiles: [dynamic]Level_Tile,
	spike_tiles: [dynamic]Level_Tile,
	ammo_pickups: [dynamic]Ammo_Pickup,
	portals: [dynamic]Level_Portal,
	player_spawn: rl.Vector2,
	enemy_spawn_points: [dynamic]rl.Vector2,
	sorcerer_spawn_points: [dynamic]rl.Vector2,
	gollux_spawn_points: [dynamic]rl.Vector2,
	projectiles: [dynamic]Projectile,
	sorcerer_orbs: [dynamic]Sorcerer_Orb,
	impacts:   [dynamic]Impact_Effect,
	enemies:   [dynamic]Enemy,
	walls: [dynamic]Solid_Wall,
	platforms: [dynamic]Platform,
	spikes: [dynamic]Spike_Hazard,
}
