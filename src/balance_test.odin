package sho_gun

import "core:testing"

@(test)
test_load_balance_settings :: proc(t: ^testing.T) {
	settings: Balance_Settings
	if !testing.expect(t, load_balance_settings(&settings, "assets/config/balance.json")) {
		return
	}
	testing.expect(t, validate_balance_settings(settings))
	testing.expect_value(t, settings.shotgun_starting_ammo, 24)
	testing.expect_value(t, settings.shotgun_max_ammo, 48)
	testing.expect_value(t, settings.shotgun_pickup_amount, 6)
}
