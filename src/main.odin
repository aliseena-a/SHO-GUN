package sho_gun

import rl "vendor:raylib"

WINDOW_WIDTH :: 960 
WINDOW_HEIGHT :: 540 

// Build the game data, load assets, and run the update/draw loop.
main :: proc() {
	// Keep all runtime state and dynamic lists together for cleanup at shutdown.
	game := Game{
		state = .TITLE,
		difficulty = .NORMAL,
		audio_volume = 1,
		player  = Player{
			position = rl.Vector2{70, WINDOW_HEIGHT - 94},
		},
		projectiles = make([dynamic]Projectile),
		sorcerer_orbs = make([dynamic]Sorcerer_Orb),
		impacts = make([dynamic]Impact_Effect),
		enemies   = make([dynamic]Enemy),
		platforms = make([dynamic]Platform),
		background_tiles = make([dynamic]Level_Tile),
		level_tiles = make([dynamic]Level_Tile),
		spike_tiles = make([dynamic]Level_Tile),
		portals = make([dynamic]Level_Portal),
		enemy_spawn_points = make([dynamic]rl.Vector2),
		sorcerer_spawn_points = make([dynamic]rl.Vector2),
		gollux_spawn_points = make([dynamic]rl.Vector2),
		walls = make([dynamic]Solid_Wall),
		spikes = make([dynamic]Spike_Hazard),
		ammo_pickups = make([dynamic]Ammo_Pickup),
	}

	defer delete(game.projectiles)
	defer delete(game.impacts)
	defer delete(game.enemies)
	defer delete(game.platforms)
	defer delete(game.spikes)
	defer delete(game.ammo_pickups)
	defer delete(game.walls)
	defer delete(game.background_tiles)
	defer delete(game.level_tiles)
	defer delete(game.spike_tiles)
	defer delete(game.portals)
	defer delete(game.enemy_spawn_points)
	defer delete(game.sorcerer_spawn_points)
	defer delete(game.gollux_spawn_points)
	defer delete(game.sorcerer_orbs)

	// Initialize the window before loading graphics or audio assets.
	rl.InitWindow(WINDOW_WIDTH, WINDOW_HEIGHT, "SHO-GUN")
	defer rl.CloseWindow()
	rl.InitAudioDevice()
	defer rl.CloseAudioDevice()
	rl.SetTargetFPS(60)
	// Load effects and looping music after audio is initialized.
	game.shotgun_sound = rl.LoadSound(
		"..\\assets\\audio\\Snake's SECOND Authentic Gun Sounds\\Full Sounds\\20 Gauge\\MP3\\20 Gauge Single.mp3",
	)
	defer rl.UnloadSound(game.shotgun_sound)
	if !rl.IsSoundReady(game.shotgun_sound) {
		panic("Could not load shotgun firing sound")
	}
	game.menu_sound = rl.LoadSound("..\\assets\\audio\\UI Soundpack\\MP3\\Minimalist8.mp3")
	defer rl.UnloadSound(game.menu_sound)
	if !rl.IsSoundReady(game.menu_sound) {
		panic("Could not load menu sound")
	}
	game.bullet_hit_sound = rl.LoadSound("..\\assets\\audio\\bullet_hit.mp3")
	defer rl.UnloadSound(game.bullet_hit_sound)
	if !rl.IsSoundReady(game.bullet_hit_sound) {
		panic("Could not load bullet impact sound")
	}
	game.enemy_hit_sound = rl.LoadSound("..\\assets\\audio\\impact_thud.mp3")
	defer rl.UnloadSound(game.enemy_hit_sound)
	if !rl.IsSoundReady(game.enemy_hit_sound) {
		panic("Could not load enemy damage sound")
	}
	game.player_hit_sound = rl.LoadSound("..\\assets\\audio\\punch_impact_hit.mp3")
	defer rl.UnloadSound(game.player_hit_sound)
	if !rl.IsSoundReady(game.player_hit_sound) {
		panic("Could not load player damage sound")
	}
	game.sword_swing_sound = rl.LoadSound("..\\assets\\audio\\swinging_staff.mp3")
	defer rl.UnloadSound(game.sword_swing_sound)
	if !rl.IsSoundReady(game.sword_swing_sound) {
		panic("Could not load sword swing sound")
	}
	game.sorcerer_cast_sound = rl.LoadSound(
		"..\\assets\\audio\\400 Sounds Pack\\Other\\whoosh_1.wav",
	)
	defer rl.UnloadSound(game.sorcerer_cast_sound)
	if !rl.IsSoundReady(game.sorcerer_cast_sound) {
		panic("Could not load Sorcerer orb cast sound")
	}
	game.knight_attack_sound = rl.LoadSound(
		"..\\assets\\audio\\400 Sounds Pack\\Weapons\\sword_clash.wav",
	)
	defer rl.UnloadSound(game.knight_attack_sound)
	if !rl.IsSoundReady(game.knight_attack_sound) {
		panic("Could not load Knight attack sound")
	}
	// Load short effects as sounds and long background tracks as music streams.
	game.death_sound = rl.LoadSound(
		"..\\assets\\audio\\400 Sounds Pack\\Musical Effects\\harpsichord_defeated.wav",
	)
	defer rl.UnloadSound(game.death_sound)
	game.victory_sound = rl.LoadSound(
		"..\\assets\\audio\\400 Sounds Pack\\Musical Effects\\harpsichord_mystery.wav",
	)
	defer rl.UnloadSound(game.victory_sound)
	game.camping_music = rl.LoadMusicStream(
		"..\\assets\\audio\\DevilTowerRPG\\06. Surt R. -- Camping.mp3",
	)
	defer rl.UnloadMusicStream(game.camping_music)
	if !rl.IsMusicReady(game.camping_music) {
		panic("Could not load Camping background music")
	}
	game.camping_music.looping = true
	game.maze_music = rl.LoadMusicStream(
		"..\\assets\\audio\\DevilTowerRPG\\08. Surt R. -- Maze [Middle Floors].mp3",
	)
	defer rl.UnloadMusicStream(game.maze_music)
	if !rl.IsMusicReady(game.maze_music) {
		panic("Could not load Maze background music")
	}
	game.maze_music.looping = true
	game.battle_music = rl.LoadMusicStream(
		"..\\assets\\audio\\DevilTowerRPG\\11. Surt R. -- Battle Against The Devil.mp3",
	)
	defer rl.UnloadMusicStream(game.battle_music)
	if !rl.IsMusicReady(game.battle_music) {
		panic("Could not load Battle Against The Devil background music")
	}
	game.battle_music.looping = true
	set_audio_volume(&game, game.audio_volume)
	if !load_balance_settings(&game.balance, "../assets/config/balance.json") {
		panic("Could not load gameplay balance settings")
	}
	game.player.speed = game.balance.player_speed
	game.shotgun_ammo = game.balance.shotgun_starting_ammo

	// Load all textures before the first frame is shown.
	// Load each texture once and release it automatically when main exits.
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
	game.player_icon_texture = rl.LoadTexture("../assets/art/my_art/PlayerHealth/PlayerIconSprite.png")
	defer rl.UnloadTexture(game.player_icon_texture)
	game.player_health_texture = rl.LoadTexture("../assets/art/my_art/PlayerHealth/PlayerHealth.png")
	defer rl.UnloadTexture(game.player_health_texture)
	game.key_texture = rl.LoadTexture("../assets/art/free_rotating_key_frakassets/key_32x32_24f.png")
	defer rl.UnloadTexture(game.key_texture)
	game.ammo_texture = rl.LoadTexture("../assets/art/2D Health & Ammo Pickups v6.2/32px/ammo-shotgun 32px.png")
	defer rl.UnloadTexture(game.ammo_texture)
	game.enemy_animations.idle = rl.LoadTexture("../assets/art/MedievalFantasyPack/Knight/noBKG_KnightIdle_strip.png")
	defer rl.UnloadTexture(game.enemy_animations.idle)
	game.enemy_animations.run = rl.LoadTexture("../assets/art/MedievalFantasyPack/Knight/noBKG_KnightRun_strip.png")
	defer rl.UnloadTexture(game.enemy_animations.run)
	game.enemy_animations.attack = rl.LoadTexture("../assets/art/MedievalFantasyPack/Knight/noBKG_KnightAttack_strip.png")
	defer rl.UnloadTexture(game.enemy_animations.attack)
	game.enemy_animations.death = rl.LoadTexture("../assets/art/MedievalFantasyPack/Knight/noBKG_KnightDeath_strip.png")
	defer rl.UnloadTexture(game.enemy_animations.death)
	game.gollux_animations.idle = rl.LoadTexture("../assets/art/gollux/gollux_idle.png")
	defer rl.UnloadTexture(game.gollux_animations.idle)
	game.gollux_animations.move = rl.LoadTexture("../assets/art/gollux/gollux_move.png")
	defer rl.UnloadTexture(game.gollux_animations.move)
	game.gollux_animations.attack = rl.LoadTexture("../assets/art/gollux/gollux_attack_B.png")
	defer rl.UnloadTexture(game.gollux_animations.attack)
	game.gollux_animations.hit = rl.LoadTexture("../assets/art/gollux/gollux_hit.png")
	defer rl.UnloadTexture(game.gollux_animations.hit)
	game.boss_animations.idle = rl.LoadTexture(
		"../assets/art/AW_Fire_Demon_Complete_v1.0/Ember/With_FX/Strips/Demon_Ember_Idle_128x112_10f.png",
	)
	defer rl.UnloadTexture(game.boss_animations.idle)
	game.boss_animations.walk = rl.LoadTexture(
		"../assets/art/AW_Fire_Demon_Complete_v1.0/Ember/With_FX/Strips/Demon_Ember_Walk_128x112_10f.png",
	)
	defer rl.UnloadTexture(game.boss_animations.walk)
	game.boss_animations.idle_to_run = rl.LoadTexture(
		"../assets/art/AW_Fire_Demon_Complete_v1.0/Ember/With_FX/Strips/Demon_Ember_IdleToRun_128x112_4f.png",
	)
	defer rl.UnloadTexture(game.boss_animations.idle_to_run)
	game.boss_animations.run = rl.LoadTexture(
		"../assets/art/AW_Fire_Demon_Complete_v1.0/Ember/With_FX/Strips/Demon_Ember_Run_128x112_8f.png",
	)
	defer rl.UnloadTexture(game.boss_animations.run)
	game.boss_animations.run_to_idle = rl.LoadTexture(
		"../assets/art/AW_Fire_Demon_Complete_v1.0/Ember/With_FX/Strips/Demon_Ember_RunToIdle_128x112_5f.png",
	)
	defer rl.UnloadTexture(game.boss_animations.run_to_idle)
	game.boss_animations.attack = rl.LoadTexture(
		"../assets/art/AW_Fire_Demon_Complete_v1.0/Ember/With_FX/Strips/Demon_Ember_Attack_200x112_16f.png",
	)
	defer rl.UnloadTexture(game.boss_animations.attack)
	game.boss_animations.attack2 = rl.LoadTexture(
		"../assets/art/AW_Fire_Demon_Complete_v1.0/Ember/With_FX/Strips/Demon_Ember_Attack2_200x112_14f.png",
	)
	defer rl.UnloadTexture(game.boss_animations.attack2)
	game.boss_animations.taunt = rl.LoadTexture(
		"../assets/art/AW_Fire_Demon_Complete_v1.0/Ember/With_FX/Strips/Demon_Ember_Taunt_128x112_16f.png",
	)
	defer rl.UnloadTexture(game.boss_animations.taunt)
	game.boss_animations.hurt = rl.LoadTexture(
		"../assets/art/AW_Fire_Demon_Complete_v1.0/Ember/With_FX/Strips/Demon_Ember_Hurt_128x112_7f.png",
	)
	defer rl.UnloadTexture(game.boss_animations.hurt)
	game.boss_animations.death = rl.LoadTexture(
		"../assets/art/AW_Fire_Demon_Complete_v1.0/Ember/With_FX/Strips/Demon_Ember_Death_160x112_26f.png",
	)
	defer rl.UnloadTexture(game.boss_animations.death)
	game.sorcerer_texture = rl.LoadTexture("../assets/art/sorcerer_villain/sorcerer_villain_transparent.png")
	defer rl.UnloadTexture(game.sorcerer_texture)
	game.sorcerer_orb_texture = rl.LoadTexture("../assets/art/Fire Pixel Bullet 16x16/All_Fire_Bullet_Pixel_16x16_01.png")
	defer rl.UnloadTexture(game.sorcerer_orb_texture)
	game.level_background_images.background1 = rl.LoadTexture("../assets/art/PixelFantasy_Caves_1.0/background1.png")
	defer rl.UnloadTexture(game.level_background_images.background1)
	game.level_background_images.background2 = rl.LoadTexture("../assets/art/PixelFantasy_Caves_1.0/background2.png")
	defer rl.UnloadTexture(game.level_background_images.background2)
	game.level_background_images.background3 = rl.LoadTexture("../assets/art/PixelFantasy_Caves_1.0/background3.png")
	defer rl.UnloadTexture(game.level_background_images.background3)
	game.level_background_images.background4a = rl.LoadTexture("../assets/art/PixelFantasy_Caves_1.0/background4a.png")
	defer rl.UnloadTexture(game.level_background_images.background4a)
	game.level_background_images.background4b = rl.LoadTexture("../assets/art/PixelFantasy_Caves_1.0/background4b.png")
	defer rl.UnloadTexture(game.level_background_images.background4b)
	game.background_tileset = rl.LoadTexture("../assets/art/PixelFantasy_Caves_1.0/props1.png")
	defer rl.UnloadTexture(game.background_tileset)
	game.level_tileset = rl.LoadTexture("../assets/art/PixelFantasy_Caves_1.0/mainlev_build.png")
	defer rl.UnloadTexture(game.level_tileset)
	game.spike_tileset = rl.LoadTexture("../assets/art/Obstacles/16-bit-spike-Sheet.png")
	defer rl.UnloadTexture(game.spike_tileset)
	// Load the starting level and populate the first set of runtime entities.
	if !load_ldtk_level(&game, "../assets/levels/world.ldtk", STARTING_LEVEL_INDEX, -1) {
		panic("Could not initialize the LDtk level")
	}
	reset_level(&game)

	// The title screen uses this flag to report whether required art loaded.
	game.assets_loaded =
		game.player_texture.id != 0 &&
		game.armed_player_texture.id != 0 &&
		game.shotgun.texture.id != 0 &&
		game.impact_texture.id != 0 &&
		game.light_slash_texture.id != 0 &&
		game.regular_slash_texture.id != 0 &&
		game.group_slash_texture.id != 0 &&
		game.player_icon_texture.id != 0 &&
		game.player_health_texture.id != 0 &&
		game.key_texture.id != 0 &&
		game.ammo_texture.id != 0 &&
		game.enemy_animations.idle.id != 0 &&
		game.enemy_animations.run.id != 0 &&
		game.enemy_animations.attack.id != 0 &&
		game.enemy_animations.death.id != 0 &&
		game.gollux_animations.idle.id != 0 &&
		game.gollux_animations.move.id != 0 &&
		game.gollux_animations.attack.id != 0 &&
		game.gollux_animations.hit.id != 0 &&
		game.boss_animations.idle.id != 0 &&
		game.boss_animations.walk.id != 0 &&
		game.boss_animations.idle_to_run.id != 0 &&
		game.boss_animations.run.id != 0 &&
		game.boss_animations.run_to_idle.id != 0 &&
		game.boss_animations.attack.id != 0 &&
		game.boss_animations.attack2.id != 0 &&
		game.boss_animations.taunt.id != 0 &&
		game.boss_animations.hurt.id != 0 &&
		game.boss_animations.death.id != 0 &&
		game.sorcerer_texture.id != 0 &&
		game.sorcerer_orb_texture.id != 0 &&
		game.level_background_images.background1.id != 0 &&
		game.level_background_images.background2.id != 0 &&
		game.level_background_images.background3.id != 0 &&
		game.level_background_images.background4a.id != 0 &&
		game.level_background_images.background4b.id != 0 &&
		game.background_tileset.id != 0 &&
		game.level_tileset.id != 0 &&
		game.spike_tileset.id != 0


	// Update gameplay, sync music to the new state, then draw the frame.
	for !rl.WindowShouldClose() {
		if rl.IsKeyPressed(.F11) {
        	rl.ToggleFullscreen()
    	}

		update_game(&game, rl.GetFrameTime())
		update_background_music(&game)
		render_game(game)
	}
}