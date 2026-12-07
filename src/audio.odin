package sho_gun

import rl "vendor:raylib"

AUDIO_VOLUME_STEP :: 0.05

// Play the shared sound used by menu navigation and selection.
play_menu_sound :: proc(game: ^Game) {
	rl.PlaySound(game.menu_sound)
}

// Keep the menu's 0-to-1 volume value inside the range expected by raylib.
clamp_audio_volume :: proc(volume: f32) -> f32 {
	return clamp(volume, 0, 1)
}

// Apply one volume setting to every music track and sound effect.
set_audio_volume :: proc(game: ^Game, volume: f32) {
	game.audio_volume = clamp_audio_volume(volume)
	rl.SetMusicVolume(game.camping_music, game.audio_volume)
	rl.SetMusicVolume(game.maze_music, game.audio_volume)
	rl.SetMusicVolume(game.battle_music, game.audio_volume)
	rl.SetSoundVolume(game.shotgun_sound, game.audio_volume)
	rl.SetSoundVolume(game.menu_sound, game.audio_volume)
	rl.SetSoundVolume(game.bullet_hit_sound, game.audio_volume)
	rl.SetSoundVolume(game.enemy_hit_sound, game.audio_volume)
	rl.SetSoundVolume(game.player_hit_sound, game.audio_volume)
	rl.SetSoundVolume(game.sword_swing_sound, game.audio_volume)
	rl.SetSoundVolume(game.sorcerer_cast_sound, game.audio_volume)
	rl.SetSoundVolume(game.knight_attack_sound, game.audio_volume)
	rl.SetSoundVolume(game.death_sound, game.audio_volume)
	rl.SetSoundVolume(game.victory_sound, game.audio_volume)
}

// Choose a track from the current level; menus, death, and invalid levels stay silent.
background_music_for_game :: proc(game: Game) -> Background_Music_Track {
	// Only gameplay screens play music, and death takes priority over the level track.
	if game.state != .PLAYING && game.state != .PAUSED {
		return .NONE
	}
	if game.player.health <= 0 || game.death_fade_active {
		return .NONE
	}
	if game.level_index == STARTING_LEVEL_INDEX {
		return .CAMPING
	}
	if game.level_index == BOSS_DESTINATION_LEVEL {
		return .BATTLE
	}
	if game.level_index >= 0 {
		return .MAZE
	}
	return .NONE
}

// Stop the old track before starting the new one.
set_background_music_track :: proc(game: ^Game, track: Background_Music_Track) {
	// Do nothing if this is already the active song.
	if game.background_music_track == track {
		return
	}
	switch game.background_music_track {
	case .CAMPING:
		rl.StopMusicStream(game.camping_music)
	case .MAZE:
		rl.StopMusicStream(game.maze_music)
	case .BATTLE:
		rl.StopMusicStream(game.battle_music)
	case .NONE:
	}

	game.background_music_track = track
	game.background_music_paused = false
	switch track {
	case .CAMPING:
		rl.PlayMusicStream(game.camping_music)
	case .MAZE:
		rl.PlayMusicStream(game.maze_music)
	case .BATTLE:
		rl.PlayMusicStream(game.battle_music)
	case .NONE:
	}
}

// Keep the active stream fed, and pause or resume it with the game state.
update_background_music :: proc(game: ^Game) {
	set_background_music_track(game, background_music_for_game(game^))
	// Paused music should keep its position and resume from where it stopped.
	if game.state == .PAUSED {
		if !game.background_music_paused {
			switch game.background_music_track {
			case .CAMPING:
				rl.PauseMusicStream(game.camping_music)
			case .MAZE:
				rl.PauseMusicStream(game.maze_music)
			case .BATTLE:
				rl.PauseMusicStream(game.battle_music)
			case .NONE:
			}
			game.background_music_paused = game.background_music_track != .NONE
		}
		return
	}
	if game.background_music_paused {
		switch game.background_music_track {
		case .CAMPING:
			rl.ResumeMusicStream(game.camping_music)
		case .MAZE:
			rl.ResumeMusicStream(game.maze_music)
		case .BATTLE:
			rl.ResumeMusicStream(game.battle_music)
		case .NONE:
		}
		game.background_music_paused = false
	}
	switch game.background_music_track {
	case .CAMPING:
		rl.UpdateMusicStream(game.camping_music)
	case .MAZE:
		rl.UpdateMusicStream(game.maze_music)
	case .BATTLE:
		rl.UpdateMusicStream(game.battle_music)
	case .NONE:
	}
}
