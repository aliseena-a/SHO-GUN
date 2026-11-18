package sho_gun

import "core:testing"
import rl "vendor:raylib"

@(test)
test_sorcerer_orbs_pass_platforms_but_stop_at_walls :: proc(t: ^testing.T) {
	game := Game{
		player = Player{position = rl.Vector2{900, 450}},
		level_size = rl.Vector2{960, 540},
		platforms = make([dynamic]Platform),
		walls = make([dynamic]Solid_Wall),
		sorcerer_orbs = make([dynamic]Sorcerer_Orb),
	}
	defer delete(game.platforms)
	defer delete(game.walls)
	defer delete(game.sorcerer_orbs)

	append(&game.platforms, Platform{
		position = rl.Vector2{42, 76},
		size = rl.Vector2{20, 16},
	})
	append(&game.walls, Solid_Wall{
		position = rl.Vector2{65, 70},
		size = rl.Vector2{10, 20},
	})
	append(&game.sorcerer_orbs, Sorcerer_Orb{
		position = rl.Vector2{40, 80},
		velocity = rl.Vector2{100, 0},
		speed = 100,
		radius = 2,
		lifetime = 5,
	})

	update_sorcerer_orbs(&game, 0.2)
	testing.expect_value(t, len(game.sorcerer_orbs), 1)
	testing.expect_value(t, game.sorcerer_orbs[0].position.x, 60)

	update_sorcerer_orbs(&game, 0.2)
	testing.expect_value(t, len(game.sorcerer_orbs), 0)
}
