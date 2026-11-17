package sho_gun

import "core:testing"
import rl "vendor:raylib"

@(test)
test_load_ldtk_world :: proc(t: ^testing.T) {
	game := Game{
		platforms = make([dynamic]Platform),
		walls = make([dynamic]Solid_Wall),
		background_tiles = make([dynamic]Level_Tile),
		level_tiles = make([dynamic]Level_Tile),
		enemy_spawn_points = make([dynamic]rl.Vector2),
	}
	defer delete(game.platforms)
	defer delete(game.walls)
	defer delete(game.background_tiles)
	defer delete(game.level_tiles)
	defer delete(game.enemy_spawn_points)

	if !testing.expect(t, load_ldtk_level(&game, "assets/levels/world.ldtk")) {
		return
	}
	testing.expect(t, len(game.level_tiles) > 0)
	testing.expect(t, len(game.background_tiles) > 0)
	testing.expect(t, len(game.walls) > 0)
	testing.expect(t, len(game.platforms) > 0)
	testing.expect_value(t, len(game.enemy_spawn_points), 2)
	testing.expect_value(t, game.player_spawn, rl.Vector2{152, 150})
	testing.expect_value(t, game.dummy_spawn, rl.Vector2{800, 376})
}
