package sho_gun

import "core:testing"

@(test)
test_load_balance_settings :: proc(t: ^testing.T) {
	settings: Balance_Settings
	if !testing.expect(t, load_balance_settings(&settings, "assets/config/balance.json")) {
		return
	}
	testing.expect_value(t, settings.player_health, 3)
	testing.expect_value(t, settings.knight_aggro_range, 220)
	testing.expect_value(t, settings.sorcerer_detection_range, 300)
	testing.expect_value(t, settings.sorcerer_orb_homing_duration, 1)
	testing.expect_value(t, settings.shotgun_pellet_count, 6)
	testing.expect_value(t, settings.sword_regular_damage, 2)
}
