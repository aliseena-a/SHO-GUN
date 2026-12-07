package sho_gun

import fmt "core:fmt"
import "core:encoding/json"
import os "core:os"

// Look up a setting only when the JSON value is an object.aaaaaaaaaa
balance_get :: proc(value: json.Value, key: string) -> (json.Value, bool) {
	object, ok := value.(json.Object)
	if !ok {
		return {}, false
	}
	field, found := object[key]
	return field, found
}

// Accept either JSON number type for settings stored as floats.
balance_float :: proc(value: json.Value) -> (f32, bool) {
	#partial switch number in value {
	case json.Integer:
		return f32(number), true
	case json.Float:
		return f32(number), true
	}
	return 0, false
}

// Read a required float setting and report a useful error when it is absent or invalid.
balance_read_float :: proc(root: json.Value, key: string, destination: ^f32) -> bool {
	value, found := balance_get(root, key)
	if !found {
		fmt.eprintln("Balance file is missing required number:", key)
		return false
	}
	number, valid := balance_float(value)
	if !valid {
		fmt.eprintln("Balance setting must be a number:", key)
		return false
	}
	destination^ = number
	return true
}

// Read integer settings strictly so fractional values are not silently truncated.
balance_read_int :: proc(root: json.Value, key: string, destination: ^int) -> bool {
	value, found := balance_get(root, key)
	if !found {
		fmt.eprintln("Balance file is missing required integer:", key)
		return false
	}
	#partial switch number in value {
	case json.Integer:
		destination^ = int(number)
		return true
	}
	fmt.eprintln("Balance setting must be an integer:", key)
	return false
}

// Reject values that could break movement, damage, or animation calculations.
validate_balance_settings :: proc(settings: Balance_Settings) -> bool {
	// Reject invalid values before they can cause broken gameplay or math.
	if settings.player_health <= 0 || settings.player_speed <= 0 ||
	   settings.knight_health <= 0 || settings.knight_speed <= 0 ||
	   settings.knight_alternate_speed <= 0 || settings.knight_aggro_range <= 0 ||
	   settings.knight_aggro_vertical_range <= 0 || settings.knight_leash_range <= 0 ||
	   settings.knight_leash_vertical_range <= 0 || settings.knight_attack_range <= 0 ||
	   settings.knight_jump_speed <= 0 || settings.knight_jump_cooldown < 0 ||
	   settings.knight_jump_reaction_delay < 0 || settings.knight_drop_threshold < 0 ||
	   settings.knight_attack_damage < 0 || settings.knight_attack_cooldown < 0 ||
	   settings.knight_spawn_idle_duration < 0 || settings.gollux_health <= 0 ||
	   settings.gollux_speed <= 0 || settings.gollux_detection_range <= 0 ||
	   settings.gollux_attack_range <= 0 || settings.gollux_attack_cooldown < 0 ||
	   settings.sorcerer_health <= 0 ||
	   settings.sorcerer_detection_range <= 0 || settings.sorcerer_detection_vertical_range <= 0 ||
	   settings.sorcerer_retreat_speed < 0 || settings.sorcerer_startup_delay < 0 ||
	   settings.sorcerer_attack_cooldown < 0 ||
	   settings.sorcerer_orb_speed <= 0 || settings.sorcerer_orb_radius <= 0 ||
	   settings.sorcerer_orb_homing_duration < 0 || settings.sorcerer_orb_lifetime <= 0 ||
	   settings.sorcerer_orb_damage < 0 || settings.shotgun_pellet_count < 2 ||
	   settings.shotgun_projectile_speed <= 0 ||
	   settings.shotgun_recoil_speed < 0 || settings.shotgun_spread_degrees < 0 ||
	   settings.shotgun_spread_degrees >= 180 || settings.shotgun_base_damage < 0 ||
	   settings.shotgun_min_damage < 0 ||
	   settings.shotgun_min_damage > settings.shotgun_base_damage ||
	   settings.shotgun_damage_falloff_distance <= 0 ||
	   settings.shotgun_starting_ammo < 0 || settings.shotgun_max_ammo <= 0 ||
	   settings.shotgun_starting_ammo > settings.shotgun_max_ammo ||
	   settings.shotgun_pickup_amount <= 0 || settings.sword_light_range <= 0 ||
	   settings.sword_regular_range <= 0 || settings.sword_group_range <= 0 ||
	   settings.sword_light_damage < 0 || settings.sword_regular_damage < 0 ||
	   settings.sword_group_damage < 0 || settings.sword_light_cooldown < 0 ||
	   settings.sword_regular_cooldown < 0 || settings.sword_group_cooldown < 0 ||
	   settings.sword_hold_threshold < 0 {
		fmt.eprintln("Balance file has a setting outside its valid range")
		return false
	}
	return true
}

// Load all gameplay tuning from JSON so balance edits only require a restart.
load_balance_settings :: proc(settings: ^Balance_Settings, path: string) -> bool {
	// Read and parse the whole settings file, then release its temporary memory.
	data, read_error := os.read_entire_file(path, context.allocator)
	if read_error != nil {
		fmt.eprintln("Could not read balance file:", path, read_error)
		return false
	}
	defer delete(data)

	root, parse_error := json.parse(data, parse_integers = true)
	if parse_error != .None {
		fmt.eprintln("Could not parse balance JSON:", parse_error)
		return false
	}
	defer json.destroy_value(root)
	// All balance fields are named values, so the file root must be an object.
	if _, ok := root.(json.Object); !ok {
		fmt.eprintln("Balance JSON root must be an object")
		return false
	}

	// Stop at the first missing or incorrectly typed setting.
	if !balance_read_int(root, "player_health", &settings.player_health) ||
	   !balance_read_float(root, "player_speed", &settings.player_speed) ||
	   !balance_read_float(root, "knight_health", &settings.knight_health) ||
	   !balance_read_float(root, "knight_speed", &settings.knight_speed) ||
	   !balance_read_float(root, "knight_alternate_speed", &settings.knight_alternate_speed) ||
	   !balance_read_float(root, "knight_aggro_range", &settings.knight_aggro_range) ||
	   !balance_read_float(root, "knight_aggro_vertical_range", &settings.knight_aggro_vertical_range) ||
	   !balance_read_float(root, "knight_leash_range", &settings.knight_leash_range) ||
	   !balance_read_float(root, "knight_leash_vertical_range", &settings.knight_leash_vertical_range) ||
	   !balance_read_float(root, "knight_attack_range", &settings.knight_attack_range) ||
	   !balance_read_float(root, "knight_jump_speed", &settings.knight_jump_speed) ||
	   !balance_read_float(root, "knight_jump_cooldown", &settings.knight_jump_cooldown) ||
	   !balance_read_float(root, "knight_jump_reaction_delay", &settings.knight_jump_reaction_delay) ||
	   !balance_read_float(root, "knight_drop_threshold", &settings.knight_drop_threshold) ||
	   !balance_read_int(root, "knight_attack_damage", &settings.knight_attack_damage) ||
	   !balance_read_float(root, "knight_attack_cooldown", &settings.knight_attack_cooldown) ||
	   !balance_read_float(root, "knight_spawn_idle_duration", &settings.knight_spawn_idle_duration) ||
	   !balance_read_float(root, "gollux_health", &settings.gollux_health) ||
	   !balance_read_float(root, "gollux_speed", &settings.gollux_speed) ||
	   !balance_read_float(root, "gollux_detection_range", &settings.gollux_detection_range) ||
	   !balance_read_float(root, "gollux_attack_range", &settings.gollux_attack_range) ||
	   !balance_read_float(root, "gollux_attack_cooldown", &settings.gollux_attack_cooldown) ||
	   !balance_read_float(root, "sorcerer_health", &settings.sorcerer_health) ||
	   !balance_read_float(root, "sorcerer_detection_range", &settings.sorcerer_detection_range) ||
	   !balance_read_float(root, "sorcerer_detection_vertical_range", &settings.sorcerer_detection_vertical_range) ||
	   !balance_read_float(root, "sorcerer_retreat_speed", &settings.sorcerer_retreat_speed) ||
	   !balance_read_float(root, "sorcerer_startup_delay", &settings.sorcerer_startup_delay) ||
	   !balance_read_float(root, "sorcerer_attack_cooldown", &settings.sorcerer_attack_cooldown) ||
	   !balance_read_float(root, "sorcerer_orb_speed", &settings.sorcerer_orb_speed) ||
	   !balance_read_float(root, "sorcerer_orb_radius", &settings.sorcerer_orb_radius) ||
	   !balance_read_float(root, "sorcerer_orb_homing_duration", &settings.sorcerer_orb_homing_duration) ||
	   !balance_read_float(root, "sorcerer_orb_lifetime", &settings.sorcerer_orb_lifetime) ||
	   !balance_read_int(root, "sorcerer_orb_damage", &settings.sorcerer_orb_damage) ||
	   !balance_read_int(root, "shotgun_pellet_count", &settings.shotgun_pellet_count) ||
	   !balance_read_float(root, "shotgun_projectile_speed", &settings.shotgun_projectile_speed) ||
	   !balance_read_float(root, "shotgun_recoil_speed", &settings.shotgun_recoil_speed) ||
	   !balance_read_float(root, "shotgun_spread_degrees", &settings.shotgun_spread_degrees) ||
	   !balance_read_float(root, "shotgun_base_damage", &settings.shotgun_base_damage) ||
	   !balance_read_float(root, "shotgun_min_damage", &settings.shotgun_min_damage) ||
	   !balance_read_float(root, "shotgun_damage_falloff_distance", &settings.shotgun_damage_falloff_distance) ||
	   !balance_read_int(root, "shotgun_starting_ammo", &settings.shotgun_starting_ammo) ||
	   !balance_read_int(root, "shotgun_max_ammo", &settings.shotgun_max_ammo) ||
	   !balance_read_int(root, "shotgun_pickup_amount", &settings.shotgun_pickup_amount) ||
	   !balance_read_float(root, "sword_light_range", &settings.sword_light_range) ||
	   !balance_read_float(root, "sword_regular_range", &settings.sword_regular_range) ||
	   !balance_read_float(root, "sword_group_range", &settings.sword_group_range) ||
	   !balance_read_float(root, "sword_light_damage", &settings.sword_light_damage) ||
	   !balance_read_float(root, "sword_regular_damage", &settings.sword_regular_damage) ||
	   !balance_read_float(root, "sword_group_damage", &settings.sword_group_damage) ||
	   !balance_read_float(root, "sword_light_cooldown", &settings.sword_light_cooldown) ||
	   !balance_read_float(root, "sword_regular_cooldown", &settings.sword_regular_cooldown) ||
	   !balance_read_float(root, "sword_group_cooldown", &settings.sword_group_cooldown) ||
	   !balance_read_float(root, "sword_hold_threshold", &settings.sword_hold_threshold) {
		return false
	}
	return validate_balance_settings(settings^)
}
