package sho_gun

import rl "vendor:raylib"

WINDOW_WIDTH :: 960
WINDOW_HEIGHT :: 540

main :: proc() {
	game := Game{
		state   = .TITLE,
		player  = Player{
			position = rl.Vector2{70, WINDOW_HEIGHT - 94},
			speed    = 260,
			health   = 3,
		},
		enemies   = make([dynamic]Enemy),
		platforms = make([dynamic]Platform),
	}

	defer delete(game.enemies)
	defer delete(game.platforms)

    // Initialize platforms and enemies
	append(&game.platforms, Platform{position = rl.Vector2{0, WINDOW_HEIGHT - 52}, size = rl.Vector2{WINDOW_WIDTH, 52}})
	append(&game.platforms, Platform{position = rl.Vector2{210, 385}, size = rl.Vector2{180, 18}})
	append(&game.platforms, Platform{position = rl.Vector2{490, 310}, size = rl.Vector2{180, 18}})
	append(&game.platforms, Platform{position = rl.Vector2{735, 395}, size = rl.Vector2{160, 18}})
	append(&game.enemies, Enemy{position = rl.Vector2{275, 355}, speed = 65, health = 2, left_bound = 215, right_bound = 360})
	append(&game.enemies, Enemy{position = rl.Vector2{545, 280}, speed = 75, health = 2, left_bound = 495, right_bound = 635})

	rl.InitWindow(WINDOW_WIDTH, WINDOW_HEIGHT, "SHO-GUN")
	defer rl.CloseWindow()
	rl.SetTargetFPS(60)

	for !rl.WindowShouldClose() {
		update_game(&game, rl.GetFrameTime())
		render_game(game)
	}
}