package sho_gun

import rl "vendor:raylib"

Player :: struct {
	position: rl.Vector2,
	speed:    f32,
	health:   int,
	velocity: rl.Vector2,
	grounded: bool,
}

Enemy :: struct {
	position: rl.Vector2,
	speed:    f32,
	health:   int,
	left_bound:  f32,
	right_bound: f32,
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
	player:    Player,
	enemies:   [dynamic]Enemy,
	platforms: [dynamic]Platform,
}
