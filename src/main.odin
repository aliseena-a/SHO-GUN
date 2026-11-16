package sho_gun

import rl "vendor:raylib"

WINDOW_WIDTH :: 960 
WINDOW_HEIGHT :: 540 

// Build the game data, load assets, and run the update/draw loop.
main :: proc() {
	game := Game{
		state   = .TITLE,
		player  = Player{
			position = rl.Vector2{70, WINDOW_HEIGHT - 94},
			speed    = 260,
			health   = 3,
		},
		projectiles = make([dynamic]Projectile),
		impacts = make([dynamic]Impact_Effect),
		enemies   = make([dynamic]Enemy),
		platforms = make([dynamic]Platform),
	}

	defer delete(game.projectiles)
	defer delete(game.impacts)
	defer delete(game.enemies)
	defer delete(game.platforms)

	// Define the platforms used by both player and enemy collision.
	append(&game.platforms, Platform{position = rl.Vector2{0, WINDOW_HEIGHT - 52}, size = rl.Vector2{WINDOW_WIDTH, 52}})
	append(&game.platforms, Platform{position = rl.Vector2{210, 385}, size = rl.Vector2{180, 18}})
	append(&game.platforms, Platform{position = rl.Vector2{490, 310}, size = rl.Vector2{180, 18}})
	append(&game.platforms, Platform{position = rl.Vector2{735, 395}, size = rl.Vector2{160, 18}})
	reset_level(&game)

	rl.InitWindow(WINDOW_WIDTH, WINDOW_HEIGHT, "SHO-GUN")
	defer rl.CloseWindow()
	rl.SetTargetFPS(60)

	// Load all textures before the first frame is shown.
	game.player_texture = rl.LoadTexture("../assets/art/my_art/player_spritesheet.png")
	defer rl.UnloadTexture(game.player_texture)
	game.armed_player_texture = rl.LoadTexture("../assets/art/my_art/sword/player_armed_spritesheet.png")
	defer rl.UnloadTexture(game.armed_player_texture)
	game.shotgun.texture = rl.LoadTexture("../assets/art/weapons pack/shotgun.png")
	defer rl.UnloadTexture(game.shotgun.texture)
	game.impact_texture = rl.LoadTexture("../assets/art/Effect and FX Pixel Part 12 Free/587.png")
	defer rl.UnloadTexture(game.impact_texture)
	game.light_slash_texture = rl.LoadTexture("../assets/art/Sword Slashes/White Slash Thin/WhiteThinSlash_spritesheet.png")
	defer rl.UnloadTexture(game.light_slash_texture)
	game.regular_slash_texture = rl.LoadTexture("../assets/art/Sword Slashes/White Slash Wide/WhiteWideSlash_spritesheet.png")
	defer rl.UnloadTexture(game.regular_slash_texture)
	game.group_slash_texture = rl.LoadTexture("../assets/art/Sword Slashes/White Group Slashes/WhiteGroupSlash_spritesheet.png")
	defer rl.UnloadTexture(game.group_slash_texture)
	game.dummy_texture = rl.LoadTexture("../assets/art/2D Sword Combat VFX/Sprite Sheet/Dummy.png")
	defer rl.UnloadTexture(game.dummy_texture)
	game.enemy_animations.idle = rl.LoadTexture("../assets/art/MedievalFantasyPack/Knight/noBKG_KnightIdle_strip.png")
	defer rl.UnloadTexture(game.enemy_animations.idle)
	game.enemy_animations.run = rl.LoadTexture("../assets/art/MedievalFantasyPack/Knight/noBKG_KnightRun_strip.png")
	defer rl.UnloadTexture(game.enemy_animations.run)
	game.enemy_animations.attack = rl.LoadTexture("../assets/art/MedievalFantasyPack/Knight/noBKG_KnightAttack_strip.png")
	defer rl.UnloadTexture(game.enemy_animations.attack)
	game.enemy_animations.death = rl.LoadTexture("../assets/art/MedievalFantasyPack/Knight/noBKG_KnightDeath_strip.png")
	defer rl.UnloadTexture(game.enemy_animations.death)

	game.assets_loaded =
		game.player_texture.id != 0 &&
		game.armed_player_texture.id != 0 &&
		game.shotgun.texture.id != 0 &&
		game.impact_texture.id != 0 &&
		game.light_slash_texture.id != 0 &&
		game.regular_slash_texture.id != 0 &&
		game.group_slash_texture.id != 0 &&
		game.dummy_texture.id != 0 &&
		game.enemy_animations.idle.id != 0 &&
		game.enemy_animations.run.id != 0 &&
		game.enemy_animations.attack.id != 0 &&
		game.enemy_animations.death.id != 0


	// Each frame updates gameplay first, then draws the current state.
	for !rl.WindowShouldClose() {
		if rl.IsKeyPressed(.F11) {
        	rl.ToggleFullscreen()
    	}
		
		update_game(&game, rl.GetFrameTime())
		render_game(game)
	}
}