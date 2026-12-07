package sho_gun

import fmt "core:fmt"
import math "core:math"
import "core:encoding/json"
import os "core:os"
import rl "vendor:raylib"

LEVEL_PROJECT_PATH :: "../assets/levels/world.ldtk"
BOSS_DESTINATION_LEVEL :: 5
BOSS_LOCATION_SPAWN_DESTINATION :: -2
STARTING_LEVEL_INDEX :: 6
STARTING_ZONE_LEVEL_INDEX :: 3
STARTING_ZONE_SPAWN_DESTINATION :: -3
GAME_ENTRY_FADE_DURATION :: 1.0
STARTING_TELEPORT_FADE_DURATION :: 1.0
BOSS_FADE_DURATION :: 0.5
BOSS_BLACK_HOLD_DURATION :: 3.0
LEVEL_BACKGROUND_1_INDEX :: 0
LEVEL_BACKGROUND_2_INDEX :: 1
LEVEL_BACKGROUND_3_INDEX :: 2
LEVEL_BACKGROUND_4A_INDEX :: 3
LEVEL_BACKGROUND_4B_INDEX :: 4

// Read one named property from a JSON object.
ldtk_get :: proc(value: json.Value, key: string) -> (json.Value, bool) {
	object, ok := value.(json.Object)
	if !ok {
		return {}, false
	}
	field, found := object[key]
	return field, found
}

// Convert a JSON number into an integer when its type is supported.
ldtk_int :: proc(value: json.Value) -> (int, bool) {
	#partial switch number in value {
	case json.Integer:
		return int(number), true
	case json.Float:
		return int(number), true
	}
	return 0, false
}

// Convert either an integer or decimal JSON number into a float.
ldtk_float :: proc(value: json.Value) -> (f32, bool) {
	#partial switch number in value {
	case json.Integer:
		return f32(number), true
	case json.Float:
		return f32(number), true
	}
	return 0, false
}

// Read a named integer field, returning false if it is missing or not numeric.
ldtk_int_field :: proc(value: json.Value, key: string) -> (int, bool) {
	field, found := ldtk_get(value, key)
	if !found {
		return 0, false
	}
	return ldtk_int(field)
}

// Read an [x, y] pair from an LDtk property.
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

// Convert LDtk background placement metadata into a source crop and destination rectangle.
ldtk_background_transform :: proc(level: json.Value) -> (Level_Background, bool) {
	bg_position, found := ldtk_get(level, "__bgPos")
	if !found {
		return Level_Background{texture_index = -1}, true
	}
	if _, is_null := bg_position.(json.Null); is_null {
		return Level_Background{texture_index = -1}, true
	}
	bg_path, bg_path_ok := ldtk_string_field(level, "bgRelPath")
	if !bg_path_ok {
		return {}, false
	}
	background_index := -1
	switch bg_path {
	case "../art/PixelFantasy_Caves_1.0/background1.png":
		background_index = LEVEL_BACKGROUND_1_INDEX
	case "../art/PixelFantasy_Caves_1.0/background2.png":
		background_index = LEVEL_BACKGROUND_2_INDEX
	case "../art/PixelFantasy_Caves_1.0/background3.png":
		background_index = LEVEL_BACKGROUND_3_INDEX
	case "../art/PixelFantasy_Caves_1.0/background4a.png":
		background_index = LEVEL_BACKGROUND_4A_INDEX
	case "../art/PixelFantasy_Caves_1.0/background4b.png":
		background_index = LEVEL_BACKGROUND_4B_INDEX
	case:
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
		texture_index = background_index,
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

// Read an integer coordinate pair such as an entity position or tile location.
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

// Convert an entity's position, pivot, and dimensions into world-space bounds.
ldtk_entity_bounds :: proc(
	entity: json.Value,
	x, y, offset_x, offset_y: int,
) -> (rl.Rectangle, bool) {
	width, width_ok := ldtk_int_field(entity, "width")
	height, height_ok := ldtk_int_field(entity, "height")
	pivot_x, pivot_y, pivot_ok := ldtk_float_pair_field(entity, "__pivot")
	if !width_ok || !height_ok || !pivot_ok {
		return {}, false
	}
	return rl.Rectangle{
		f32(x + offset_x) - f32(width) * pivot_x,
		f32(y + offset_y) - f32(height) * pivot_y,
		f32(width),
		f32(height),
	}, true
}

// Keep parse failures visible instead of loading a partially valid level.
ldtk_load_error :: proc(message: string) -> bool {
	fmt.eprintln("LDtk level load failed:", message)
	return false
}

// Find a named entity field such as a portal destination or spawn identifier.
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

// Locate the requested spawn and apply entity-specific feet positioning.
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
				position.x -= f32(PLAYER_WIDTH) / 2
				position.y -= f32(PLAYER_HEIGHT)
			} else if entity_name == "Boss_Location" {
				position.x -= f32(PLAYER_WIDTH) / 2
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
	// Copy each tile's world position, atlas position, and flip flags into runtime data.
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
// Resolve an IntGrid label to its numeric value instead of hard-coding editor IDs.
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
	// Parse into temporary JSON data and release it after building the runtime level.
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
	// Choose a spawn type based on how the player is entering this level.
	spawn_name := "PlayerSpawn"
	if spawn_destination == STARTING_ZONE_SPAWN_DESTINATION {
		spawn_name = "Starting_Zone"
	} else if spawn_destination == BOSS_LOCATION_SPAWN_DESTINATION {
		spawn_name = "Boss_Location"
	} else if spawn_destination >= 0 {
		spawn_name = "PlayerStart"
	}
	spawn, spawn_found := ldtk_find_spawn(level, spawn_name, spawn_destination)
	if !spawn_found {
		if spawn_destination == STARTING_ZONE_SPAWN_DESTINATION {
			return ldtk_load_error("selected starting level needs a Starting_Zone entity")
		} else if spawn_destination == BOSS_LOCATION_SPAWN_DESTINATION {
			return ldtk_load_error("selected boss level needs a Boss_Location entity")
		} else if spawn_destination >= 0 {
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
	spike_value, spike_value_found := ldtk_intgrid_value(root, "Wall", "spikes")
	if !wall_value_found || !platform_value_found || !spike_value_found ||
	   wall_value == platform_value || wall_value == spike_value || platform_value == spike_value {
		return ldtk_load_error("Wall IntGrid needs distinct 'wall', 'platform', and 'spikes' values")
	}

	// Replace old level data before collecting tiles, collisions, and entities.
	game.level_size = rl.Vector2{f32(level_width), f32(level_height)}
	game.level_background = background
	game.level_index = level_index
	game.player_spawn = spawn
	clear(&game.portals)
	clear(&game.platforms)
	clear(&game.spikes)
	clear(&game.walls)
	clear(&game.background_tiles)
	clear(&game.level_tiles)
	clear(&game.spike_tiles)
	clear(&game.enemy_spawn_points)
	clear(&game.sorcerer_spawn_points)
	clear(&game.gollux_spawn_points)
	clear(&game.ammo_pickups)
	game.key_available = false
	game.boss_entrance_available = false
	game.starting_teleport_available = false
	game.starting_zone_position = {}
	game.starting_zone_found = false
	game.boss_location_found = false
	game.boss_spawn = {}
	game.boss_spawn_found = false
	// Build each level layer according to its LDtk layer name.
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
		case "Spikes":
			if !ldtk_load_tile_layer(&game.spike_tiles, layer_value, offset_x, offset_y) {
				return false
			}

		case "Wall":
			// Turn each row of IntGrid cells into merged collision rectangles.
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
					if cell_value != wall_value && cell_value != platform_value &&
					   cell_value != spike_value {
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
					} else if run_value == platform_value {
						append(&game.platforms, Platform{collision_position, collision_size})
					} else {
						append(&game.spikes, Spike_Hazard{collision_position, collision_size})
					}
				}
			}

		case "Entities":
			// Store entity positions and bounds for gameplay to use after loading.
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
				// Each LDtk entity identifier maps to one runtime spawn or trigger.
				switch entity_name {
				case "Enemy1":
					append(&game.enemy_spawn_points, rl.Vector2{position.x, position.y - ENEMY_HEIGHT})
				case "Enemy2":
					append(&game.sorcerer_spawn_points, rl.Vector2{position.x, position.y - SORCERER_HEIGHT})
				case "Enemy3":
					append(&game.gollux_spawn_points, rl.Vector2{
						position.x,
						position.y - GOLLUX_HEIGHT,
					})
				case "Boss":
					game.boss_spawn = position
					game.boss_spawn_found = true
				case "Ammo":
					bounds, bounds_ok := ldtk_entity_bounds(
						entity_value,
						x,
						y,
						offset_x,
						offset_y,
					)
					if !bounds_ok {
						return ldtk_load_error("Ammo is missing its bounds or pivot")
					}
					append(&game.ammo_pickups, Ammo_Pickup{
						position = rl.Vector2{bounds.x, bounds.y},
						size = rl.Vector2{bounds.width, bounds.height},
					})
				case "Key":
					bounds, bounds_ok := ldtk_entity_bounds(
						entity_value,
						x,
						y,
						offset_x,
						offset_y,
					)
					if !bounds_ok {
						return ldtk_load_error("Key is missing its bounds or pivot")
					}
					game.key_position = rl.Vector2{bounds.x, bounds.y}
					game.key_size = rl.Vector2{bounds.width, bounds.height}
					game.key_available = !game.has_key
				case "Boss_Entrance":
					bounds, bounds_ok := ldtk_entity_bounds(
						entity_value,
						x,
						y,
						offset_x,
						offset_y,
					)
					if !bounds_ok {
						return ldtk_load_error("Boss_Entrance is missing its bounds or pivot")
					}
					game.boss_entrance_position = rl.Vector2{bounds.x, bounds.y}
					game.boss_entrance_size = rl.Vector2{bounds.width, bounds.height}
					game.boss_entrance_available = true
				case "Starting_Teleport":
					bounds, bounds_ok := ldtk_entity_bounds(
						entity_value,
						x,
						y,
						offset_x,
						offset_y,
					)
					if !bounds_ok {
						return ldtk_load_error("Starting_Teleport is missing its bounds or pivot")
					}
					game.starting_teleport_position = rl.Vector2{bounds.x, bounds.y}
					game.starting_teleport_size = rl.Vector2{bounds.width, bounds.height}
					game.starting_teleport_available = true
				case "Boss_Location":
					if !game.boss_location_found {
						game.boss_location = position
						game.boss_location_found = true
					}
				case "Starting_Zone":
					game.starting_zone_position = position
					game.starting_zone_found = true
				case "Portal":
					fields_value, fields_found := ldtk_get(entity_value, "fieldInstances")
					if !fields_found {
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
					bounds, bounds_ok := ldtk_entity_bounds(
						entity_value,
						x,
						y,
						offset_x,
						offset_y,
					)
					if !bounds_ok {
						return ldtk_load_error("Portal is missing its bounds or pivot")
					}
					append(&game.portals, Level_Portal{
						position = rl.Vector2{bounds.x, bounds.y},
						size = rl.Vector2{bounds.width, bounds.height},
						destination_index = destination_index,
					})
				}
			}
		}
	}

	if len(game.platforms) == 0 && len(game.walls) == 0 {
		return ldtk_load_error("Wall IntGrid needs at least one solid cell")
	}
	if level_index == BOSS_DESTINATION_LEVEL && !game.boss_location_found {
		return ldtk_load_error("boss destination level is missing its Boss_Location entity")
	}

	return true
}

try_collect_key :: proc(game: ^Game) -> bool {
	if !game.key_available {
		return false
	}
	player_rect := rl.Rectangle{
		game.player.position.x,
		game.player.position.y,
		f32(PLAYER_WIDTH),
		f32(PLAYER_HEIGHT),
	}
	key_rect := rl.Rectangle{
		game.key_position.x,
		game.key_position.y,
		game.key_size.x,
		game.key_size.y,
	}
	if !rl.CheckCollisionRecs(player_rect, key_rect) {
		return false
	}
	game.key_available = false
	game.has_key = true
	game.key_animation_time = 0
	return true
}

// Restore ammo only when the player overlaps a pickup and has room for it.
try_collect_ammo :: proc(game: ^Game) -> bool {
	if game.shotgun_ammo >= game.balance.shotgun_max_ammo {
		return false
	}
	player_rect := rl.Rectangle{
		game.player.position.x,
		game.player.position.y,
		f32(PLAYER_WIDTH),
		f32(PLAYER_HEIGHT),
	}
	collected := false
	for pickup_index := len(game.ammo_pickups) - 1; pickup_index >= 0; pickup_index -= 1 {
		pickup := game.ammo_pickups[pickup_index]
		pickup_rect := rl.Rectangle{
			pickup.position.x,
			pickup.position.y,
			pickup.size.x,
			pickup.size.y,
		}
		if !rl.CheckCollisionRecs(player_rect, pickup_rect) {
			continue
		}
		game.shotgun_ammo = min(
			game.shotgun_ammo + game.balance.shotgun_pickup_amount,
			game.balance.shotgun_max_ammo,
		)
		ordered_remove(&game.ammo_pickups, pickup_index)
		collected = true
	}
	return collected
}

try_begin_boss_entrance_transition :: proc(game: ^Game) -> bool {
	// The entrance is locked until the player has collected the key.
	if !game.has_key || !game.boss_entrance_available ||
	   game.boss_transition_phase != .NONE {
		return false
	}
	player_rect := rl.Rectangle{
		game.player.position.x,
		game.player.position.y,
		f32(PLAYER_WIDTH),
		f32(PLAYER_HEIGHT),
	}
	entrance_rect := rl.Rectangle{
		game.boss_entrance_position.x,
		game.boss_entrance_position.y,
		game.boss_entrance_size.x,
		game.boss_entrance_size.y,
	}
	if !rl.CheckCollisionRecs(player_rect, entrance_rect) {
		return false
	}
	game.boss_transition_phase = .FADE_OUT
	game.boss_transition_timer = 0
	return true
}

try_starting_teleport :: proc(game: ^Game) -> bool {
	// Start the fade only when the player overlaps the teleport and no fade is active.
	if !game.starting_teleport_available || game.starting_teleport_phase != .NONE {
		return false
	}
	player_rect := rl.Rectangle{
		game.player.position.x,
		game.player.position.y,
		f32(PLAYER_WIDTH),
		f32(PLAYER_HEIGHT),
	}
	teleport_rect := rl.Rectangle{
		game.starting_teleport_position.x,
		game.starting_teleport_position.y,
		game.starting_teleport_size.x,
		game.starting_teleport_size.y,
	}
	if !rl.CheckCollisionRecs(player_rect, teleport_rect) {
		return false
	}
	game.starting_teleport_phase = .FADE_OUT
	game.starting_teleport_timer = 0
	return true
}

complete_starting_teleport :: proc(game: ^Game, path: string) -> bool {
	// Preserve health while replacing the current level with the Starting Zone.
	health := game.player.health
	if !load_ldtk_level(
		game,
		path,
		STARTING_ZONE_LEVEL_INDEX,
		STARTING_ZONE_SPAWN_DESTINATION,
	) {
		return false
	}
	reset_level(game)
	game.player.health = health
	return true
}

// Advance the fade phases and load the Starting Zone at the black midpoint.
advance_starting_teleport :: proc(game: ^Game, path: string, delta_time: f32) {
	game.starting_teleport_timer += delta_time
	switch game.starting_teleport_phase {
	case .NONE:
	case .FADE_OUT:
		if game.starting_teleport_timer >= STARTING_TELEPORT_FADE_DURATION {
			game.starting_teleport_phase = .FADE_IN
			game.starting_teleport_timer = 0
			if !complete_starting_teleport(game, path) {
				fmt.eprintln("Starting teleport could not complete; returning from the fade")
			}
		}
	case .FADE_IN:
		if game.starting_teleport_timer >= STARTING_TELEPORT_FADE_DURATION {
			game.starting_teleport_phase = .NONE
			game.starting_teleport_timer = 0
		}
	}
}

complete_boss_entrance_transition :: proc(game: ^Game, path: string) -> bool {
	// Preserve health when moving into the boss arena and clear the used key.
	health := game.player.health
	if !load_ldtk_level(game, path, BOSS_DESTINATION_LEVEL, BOSS_LOCATION_SPAWN_DESTINATION) {
		return false
	}
	if !game.boss_location_found {
		fmt.eprintln("Boss transition failed: destination has no Boss_Location")
		return false
	}
	reset_level(game)
	game.player.health = health
	game.has_key = false
	game.key_animation_time = 0
	game.player.velocity = {}
	game.player.grounded = false
	return true
}

// Fade out, hold on black while loading the boss arena, then fade back in.
advance_boss_entrance_transition :: proc(game: ^Game, path: string, delta_time: f32) {
	game.boss_transition_timer += delta_time
	switch game.boss_transition_phase {
	case .NONE:
	case .FADE_OUT:
		if game.boss_transition_timer >= BOSS_FADE_DURATION {
			game.boss_transition_phase = .BLACK_HOLD
			game.boss_transition_timer -= BOSS_FADE_DURATION
		}
	case .BLACK_HOLD:
		if game.boss_transition_timer >= BOSS_BLACK_HOLD_DURATION {
			game.boss_transition_phase = .FADE_IN
			game.boss_transition_timer = 0
			if !complete_boss_entrance_transition(game, path) {
				fmt.eprintln("Boss transition could not complete; returning from the black screen")
			}
		}
	case .FADE_IN:
		if game.boss_transition_timer >= BOSS_FADE_DURATION {
			game.boss_transition_phase = .NONE
			game.boss_transition_timer = 0
		}
	}
}

// Load the level and move the player to its PlayerStart when a portal is touched.
try_level_portal_transition :: proc(game: ^Game, path: string) -> bool {
	player_rect := rl.Rectangle{
		game.player.position.x,
		game.player.position.y,
		f32(PLAYER_WIDTH),
		f32(PLAYER_HEIGHT),
	}
	// Load the first portal touched and use the old level as the return destination.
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
	// Use the platform under the spawn when possible; otherwise use the full level width.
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
	return 0, max(0, game.level_size.x - ENEMY_WIDTH)
}
