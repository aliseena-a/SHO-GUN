package sho_gun

import fmt "core:fmt"
import math "core:math"
import "core:encoding/json"
import os "core:os"
import rl "vendor:raylib"

LEVEL_PROJECT_PATH :: "../assets/levels/world.ldtk"

ldtk_get :: proc(value: json.Value, key: string) -> (json.Value, bool) {
	object, ok := value.(json.Object)
	if !ok {
		return {}, false
	}
	field, found := object[key]
	return field, found
}

ldtk_int :: proc(value: json.Value) -> (int, bool) {
	#partial switch number in value {
	case json.Integer:
		return int(number), true
	case json.Float:
		return int(number), true
	}
	return 0, false
}

ldtk_float :: proc(value: json.Value) -> (f32, bool) {
	#partial switch number in value {
	case json.Integer:
		return f32(number), true
	case json.Float:
		return f32(number), true
	}
	return 0, false
}

ldtk_int_field :: proc(value: json.Value, key: string) -> (int, bool) {
	field, found := ldtk_get(value, key)
	if !found {
		return 0, false
	}
	return ldtk_int(field)
}

ldtk_float_pair_field :: proc(value: json.Value, key: string) -> (f32, f32, bool) {
	field, found := ldtk_get(value, key)
	if !found {
		return 0, 0, false
	}
	pair, ok := field.(json.Array)
	if !ok || len(pair) < 2 {
		return 0, 0, false
	}
	x, x_ok := ldtk_float(pair[0])
	y, y_ok := ldtk_float(pair[1])
	return x, y, x_ok && y_ok
}

ldtk_background_transform :: proc(level: json.Value) -> (Level_Background, bool) {
	bg_position, found := ldtk_get(level, "__bgPos")
	if !found {
		return {}, false
	}
	top_x, top_y, top_ok := ldtk_float_pair_field(bg_position, "topLeftPx")
	scale_x, scale_y, scale_ok := ldtk_float_pair_field(bg_position, "scale")
	crop_value, crop_found := ldtk_get(bg_position, "cropRect")
	if !top_ok || !scale_ok || !crop_found {
		return {}, false
	}
	crop, crop_ok := crop_value.(json.Array)
	if !crop_ok || len(crop) < 4 {
		return {}, false
	}
	source_x, source_x_ok := ldtk_float(crop[0])
	source_y, source_y_ok := ldtk_float(crop[1])
	source_width, source_width_ok := ldtk_float(crop[2])
	source_height, source_height_ok := ldtk_float(crop[3])
	if !source_x_ok || !source_y_ok || !source_width_ok || !source_height_ok {
		return {}, false
	}
	return Level_Background{
		source = rl.Rectangle{source_x, source_y, source_width, source_height},
		destination = rl.Rectangle{
			top_x,
			top_y,
			source_width * scale_x,
			source_height * scale_y,
		},
	}, true
}

ldtk_string_field :: proc(value: json.Value, key: string) -> (string, bool) {
	field, found := ldtk_get(value, key)
	if !found {
		return "", false
	}
	text, ok := field.(json.String)
	return string(text), ok
}

ldtk_pair_field :: proc(value: json.Value, key: string) -> (int, int, bool) {
	field, found := ldtk_get(value, key)
	if !found {
		return 0, 0, false
	}
	pair, ok := field.(json.Array)
	if !ok || len(pair) < 2 {
		return 0, 0, false
	}
	x, x_ok := ldtk_int(pair[0])
	y, y_ok := ldtk_int(pair[1])
	return x, y, x_ok && y_ok
}

ldtk_load_error :: proc(message: string) -> bool {
	fmt.eprintln("LDtk level load failed:", message)
	return false
}

ldtk_entity_int_field :: proc(entity: json.Value, field_name: string) -> (int, bool) {
	fields_value, fields_found := ldtk_get(entity, "fieldInstances")
	if !fields_found {
		return 0, false
	}
	fields, fields_ok := fields_value.(json.Array)
	if !fields_ok {
		return 0, false
	}
	for field in fields {
		name, name_ok := ldtk_string_field(field, "__identifier")
		if name_ok && name == field_name {
			value, value_found := ldtk_get(field, "__value")
			if value_found {
				return ldtk_int(value)
			}
			return 0, false
		}
	}
	return 0, false
}

ldtk_find_spawn :: proc(
	level: json.Value,
	entity_name: string,
	spawn_destination: int,
) -> (rl.Vector2, bool) {
	layers_value, layers_found := ldtk_get(level, "layerInstances")
	if !layers_found {
		return {}, false
	}
	layers, layers_ok := layers_value.(json.Array)
	if !layers_ok {
		return {}, false
	}
	for layer in layers {
		layer_name, name_ok := ldtk_string_field(layer, "__identifier")
		if !name_ok || layer_name != "Entities" {
			continue
		}
		offset_x, offset_x_ok := ldtk_int_field(layer, "__pxTotalOffsetX")
		offset_y, offset_y_ok := ldtk_int_field(layer, "__pxTotalOffsetY")
		entities_value, entities_found := ldtk_get(layer, "entityInstances")
		if !offset_x_ok || !offset_y_ok || !entities_found {
			return {}, false
		}
		entities, entities_ok := entities_value.(json.Array)
		if !entities_ok {
			return {}, false
		}
		for entity in entities {
			name, entity_name_ok := ldtk_string_field(entity, "__identifier")
			if !entity_name_ok || name != entity_name {
				continue
			}
			if entity_name == "PlayerStart" {
				destination, destination_found := ldtk_entity_int_field(entity, "spawn_destination")
				if !destination_found || destination != spawn_destination {
					continue
				}
			}
			x, y, position_ok := ldtk_pair_field(entity, "px")
			if !position_ok {
				return {}, false
			}
			position := rl.Vector2{f32(x + offset_x), f32(y + offset_y)}
			if entity_name == "PlayerSpawn" {
				position.y -= f32(PLAYER_HEIGHT)
			}
			return position, true
		}
	}
	return {}, false
}

ldtk_load_tile_layer :: proc(
	tiles: ^[dynamic]Level_Tile,
	layer_value: json.Value,
	offset_x, offset_y: int,
) -> bool {
	tiles_value, found := ldtk_get(layer_value, "gridTiles")
	if !found {
		return ldtk_load_error("tile layer has no gridTiles")
	}
	layer_tiles, array_ok := tiles_value.(json.Array)
	if !array_ok {
		return ldtk_load_error("tile layer gridTiles is not an array")
	}
	for tile_value in layer_tiles {
		x, y, position_ok := ldtk_pair_field(tile_value, "px")
		source_x, source_y, source_ok := ldtk_pair_field(tile_value, "src")
		flags, flags_ok := ldtk_int_field(tile_value, "f")
		if !position_ok || !source_ok || !flags_ok {
			return ldtk_load_error("tile is missing its position, source, or flip flags")
		}
		append(tiles, Level_Tile{
			position = rl.Vector2{f32(x + offset_x), f32(y + offset_y)},
			source = rl.Vector2{f32(source_x), f32(source_y)},
			flip_flags = flags,
		})
	}
	return true
}

// Read the numeric IntGrid value by its LDtk identifier rather than assuming an ID.
ldtk_intgrid_value :: proc(root: json.Value, layer_name, value_name: string) -> (int, bool) {
	defs, defs_found := ldtk_get(root, "defs")
	if !defs_found {
		return 0, false
	}
	layers_value, layers_found := ldtk_get(defs, "layers")
	if !layers_found {
		return 0, false
	}
	layers, ok := layers_value.(json.Array)
	if !ok {
		return 0, false
	}
	for layer in layers {
		identifier, identifier_ok := ldtk_string_field(layer, "identifier")
		if !identifier_ok || identifier != layer_name {
			continue
		}
		values_value, intgrid_found := ldtk_get(layer, "intGridValues")
		if !intgrid_found {
			return 0, false
		}
		values, values_ok := values_value.(json.Array)
		if !values_ok {
			return 0, false
		}
		for value in values {
			name, name_ok := ldtk_string_field(value, "identifier")
			if name_ok && name == value_name {
				return ldtk_int_field(value, "value")
			}
		}
	}
	return 0, false
}

// Load one level by its zero-based position in the LDtk levels array.
load_ldtk_level :: proc(
	game: ^Game,
	path: string,
	level_index: int,
	spawn_destination: int,
) -> bool {
	data, read_error := os.read_entire_file(path, context.allocator)
	if read_error != nil {
		fmt.eprintln("Could not read LDtk level:", path, read_error)
		return false
	}
	defer delete(data)

	root, parse_error := json.parse(data, parse_integers = true)
	if parse_error != .None {
		fmt.eprintln("Could not parse LDtk JSON:", parse_error)
		return false
	}
	defer json.destroy_value(root)

	levels_value, ok := ldtk_get(root, "levels")
	if !ok {
		return ldtk_load_error("missing levels array")
	}
	levels, levels_ok := levels_value.(json.Array)
	if !levels_ok || level_index < 0 || level_index >= len(levels) {
		return ldtk_load_error("requested level index is outside the levels array")
	}
	level := levels[level_index]
	level_width, width_ok := ldtk_int_field(level, "pxWid")
	level_height, height_ok := ldtk_int_field(level, "pxHei")
	if !width_ok || !height_ok {
		return ldtk_load_error("level is missing its pixel dimensions")
	}
	spawn_name := "PlayerSpawn"
	if spawn_destination >= 0 {
		spawn_name = "PlayerStart"
	}
	spawn, spawn_found := ldtk_find_spawn(level, spawn_name, spawn_destination)
	if !spawn_found {
		if spawn_destination >= 0 {
			return ldtk_load_error(
				"selected level needs a PlayerStart whose spawn_destination matches the level you came from",
			)
		}
		return ldtk_load_error("selected level is missing its PlayerSpawn entity")
	}
	background, background_ok := ldtk_background_transform(level)
	if !background_ok {
		return ldtk_load_error("level is missing valid background image placement metadata")
	}

	layers_value, layers_found := ldtk_get(level, "layerInstances")
	if !layers_found {
		return ldtk_load_error("level has no layerInstances")
	}
	layers, layers_ok := layers_value.(json.Array)
	if !layers_ok {
		return ldtk_load_error("layerInstances is not an array")
	}
	wall_value, wall_value_found := ldtk_intgrid_value(root, "Wall", "wall")
	platform_value, platform_value_found := ldtk_intgrid_value(root, "Wall", "platform")
	if !wall_value_found || !platform_value_found || wall_value == platform_value {
		return ldtk_load_error("Wall IntGrid needs distinct 'wall' and 'platform' values")
	}

	game.level_size = rl.Vector2{f32(level_width), f32(level_height)}
	game.level_background = background
	game.level_index = level_index
	game.player_spawn = spawn
	clear(&game.portals)
	clear(&game.platforms)
	clear(&game.walls)
	clear(&game.background_tiles)
	clear(&game.level_tiles)
	clear(&game.enemy_spawn_points)
	clear(&game.sorcerer_spawn_points)
	game.dummy_spawn = {}
	dummy_spawn_found := false

	for layer_value in layers {
		layer_name, name_ok := ldtk_string_field(layer_value, "__identifier")
		if !name_ok {
			return ldtk_load_error("a layer is missing its identifier")
		}
		offset_x, offset_x_ok := ldtk_int_field(layer_value, "__pxTotalOffsetX")
		offset_y, offset_y_ok := ldtk_int_field(layer_value, "__pxTotalOffsetY")
		if !offset_x_ok || !offset_y_ok {
			return ldtk_load_error("a layer is missing its pixel offset")
		}

		switch layer_name {
		case "Background":
			if !ldtk_load_tile_layer(&game.background_tiles, layer_value, offset_x, offset_y) {
				return false
			}
		case "Tiles":
			if !ldtk_load_tile_layer(&game.level_tiles, layer_value, offset_x, offset_y) {
				return false
			}

		case "Wall":
			grid_size, grid_ok := ldtk_int_field(layer_value, "__gridSize")
			grid_width, width_ok := ldtk_int_field(layer_value, "__cWid")
			grid_height, height_ok := ldtk_int_field(layer_value, "__cHei")
			cells_value, cells_found := ldtk_get(layer_value, "intGridCsv")
			if !grid_ok || !width_ok || !height_ok || !cells_found || grid_size <= 0 {
				return ldtk_load_error("Wall layer is missing its IntGrid dimensions or cells")
			}
			cells, array_ok := cells_value.(json.Array)
			if !array_ok || len(cells) != grid_width * grid_height {
				return ldtk_load_error("Wall IntGrid cell count does not match its dimensions")
			}

			// Merge same-value cells across each row to reduce collision shapes.
			for y in 0..<grid_height {
				x := 0
				for x < grid_width {
					cell_value, cell_ok := ldtk_int(cells[y * grid_width + x])
					if !cell_ok {
						return ldtk_load_error("Wall IntGrid contains a non-integer cell")
					}
					if cell_value == 0 {
						x += 1
						continue
					}
					if cell_value != wall_value && cell_value != platform_value {
						return ldtk_load_error("Wall IntGrid contains an undefined value")
					}

					run_start := x
					run_value := cell_value
					for x < grid_width {
						run_cell, run_ok := ldtk_int(cells[y * grid_width + x])
						if !run_ok {
							return ldtk_load_error("Wall IntGrid contains a non-integer cell")
						}
						if run_cell != run_value {
							break
						}
						x += 1
					}
					collision_position := rl.Vector2{
						f32(run_start * grid_size + offset_x),
						f32(y * grid_size + offset_y),
					}
					collision_size := rl.Vector2{f32((x - run_start) * grid_size), f32(grid_size)}
					if run_value == wall_value {
						append(&game.walls, Solid_Wall{collision_position, collision_size})
					} else {
						append(&game.platforms, Platform{collision_position, collision_size})
					}
				}
			}

		case "Entities":
			entities_value, found := ldtk_get(layer_value, "entityInstances")
			if !found {
				return ldtk_load_error("Entities layer has no entityInstances")
			}
			entities, array_ok := entities_value.(json.Array)
			if !array_ok {
				return ldtk_load_error("Entities entityInstances is not an array")
			}
			for entity_value in entities {
				entity_name, entity_name_ok := ldtk_string_field(entity_value, "__identifier")
				x, y, position_ok := ldtk_pair_field(entity_value, "px")
				if !entity_name_ok || !position_ok {
					return ldtk_load_error("an entity is missing its identifier or position")
				}
				position := rl.Vector2{f32(x + offset_x), f32(y + offset_y)}
				switch entity_name {
				case "Enemy1":
					append(&game.enemy_spawn_points, rl.Vector2{position.x, position.y - ENEMY_HEIGHT})
				case "Enemy2":
					append(&game.sorcerer_spawn_points, rl.Vector2{position.x, position.y - SORCERER_HEIGHT})
				case "Dummy":
					game.dummy_spawn = rl.Vector2{position.x, position.y - DUMMY_HEIGHT}
					dummy_spawn_found = true
				case "Portal":
					width, width_ok := ldtk_int_field(entity_value, "width")
					height, height_ok := ldtk_int_field(entity_value, "height")
					pivot_x, pivot_y, pivot_ok := ldtk_float_pair_field(entity_value, "__pivot")
					fields_value, fields_found := ldtk_get(entity_value, "fieldInstances")
					if !width_ok || !height_ok || !pivot_ok || !fields_found {
						return ldtk_load_error("Portal is missing its bounds or level_destination field")
					}
					fields, fields_ok := fields_value.(json.Array)
					if !fields_ok {
						return ldtk_load_error("Portal fieldInstances is not an array")
					}
					destination_found := false
					destination_index := 0
					for field in fields {
						field_name, field_name_ok := ldtk_string_field(field, "__identifier")
						if field_name_ok && field_name == "level_destination" {
							value, value_found := ldtk_get(field, "__value")
							if value_found {
								destination_index, destination_found = ldtk_int(value)
							}
							break
						}
					}
					if !destination_found || destination_index < 0 || destination_index >= len(levels) {
						return ldtk_load_error("Portal level_destination must be a valid zero-based level index")
					}
					append(&game.portals, Level_Portal{
						position = rl.Vector2{
							f32(x + offset_x) - f32(width) * pivot_x,
							f32(y + offset_y) - f32(height) * pivot_y,
						},
						size = rl.Vector2{f32(width), f32(height)},
						destination_index = destination_index,
					})
				}
			}
		}
	}

	if len(game.platforms) == 0 && len(game.walls) == 0 {
		return ldtk_load_error("Wall IntGrid needs at least one solid cell")
	}

	// Keep the training dummy on the lowest platform if no Dummy entity is placed.
	if !dummy_spawn_found {
		dummy_x := min(f32(800), f32(level_width) - DUMMY_WIDTH)
		ground_y: f32
		for platform in game.platforms {
			overlaps_x := dummy_x + DUMMY_WIDTH > platform.position.x &&
				dummy_x < platform.position.x + platform.size.x
			if overlaps_x && platform.position.y > ground_y {
				ground_y = platform.position.y
			}
		}
		for wall in game.walls {
			overlaps_x := dummy_x + DUMMY_WIDTH > wall.position.x &&
				dummy_x < wall.position.x + wall.size.x
			if overlaps_x && wall.position.y > ground_y {
				ground_y = wall.position.y
			}
		}
		game.dummy_spawn = rl.Vector2{dummy_x, ground_y - DUMMY_HEIGHT}
	}

	return true
}

// Load the level and move the player to its PlayerStart when a portal is touched.
try_level_portal_transition :: proc(game: ^Game, path: string) -> bool {
	player_rect := rl.Rectangle{
		game.player.position.x,
		game.player.position.y,
		f32(PLAYER_WIDTH),
		f32(PLAYER_HEIGHT),
	}
	for portal in game.portals {
		portal_rect := rl.Rectangle{
			portal.position.x,
			portal.position.y,
			portal.size.x,
			portal.size.y,
		}
		if !rl.CheckCollisionRecs(player_rect, portal_rect) {
			continue
		}

		health := game.player.health
		source_level_index := game.level_index
		if !load_ldtk_level(game, path, portal.destination_index, source_level_index) {
			return false
		}
		reset_level(game)
		game.player.health = health
		return true
	}
	return false
}

// Find patrol limits from the collision platform directly beneath an enemy.
enemy_patrol_bounds :: proc(game: Game, enemy_position: rl.Vector2) -> (f32, f32) {
	enemy_bottom := enemy_position.y + ENEMY_HEIGHT
	for platform in game.platforms {
		overlaps_x := enemy_position.x + ENEMY_WIDTH > platform.position.x &&
			enemy_position.x < platform.position.x + platform.size.x
		if overlaps_x && math.abs(enemy_bottom - platform.position.y) <= 1.5 {
			return platform.position.x, platform.position.x + platform.size.x - ENEMY_WIDTH
		}
	}
	for wall in game.walls {
		overlaps_x := enemy_position.x + ENEMY_WIDTH > wall.position.x &&
			enemy_position.x < wall.position.x + wall.size.x
		if overlaps_x && math.abs(enemy_bottom-wall.position.y) <= 1.5 {
			return wall.position.x, wall.position.x + wall.size.x - ENEMY_WIDTH
		}
	}
	return 0, f32(WINDOW_WIDTH) - ENEMY_WIDTH
}
