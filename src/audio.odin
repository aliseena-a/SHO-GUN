package sho_gun

import rl "vendor:raylib"

MUSIC_VOLUME_STEP :: 0.05

// Keep the menu's 0-to-1 volume value inside the range expected by raylib.
clamp_music_volume :: proc(volume: f32) -> f32 {
	return clamp(volume, 0, 1)
}

// Apply one music-volume setting to every track so switching songs keeps the same level.
set_music_volume :: proc(game: ^Game, volume: f32) {
	game.music_volume = clamp_music_volume(volume)
	rl.SetMusicVolume(game.camping_music, game.music_volume)
	rl.SetMusicVolume(game.maze_music, game.music_volume)
	rl.SetMusicVolume(game.battle_music, game.music_volume)
}

// Choose a track from the current level; menus, death, and invalid levels stay silent.
background_music_for_game :: proc(game: Game) -> Background_Music_Track {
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
