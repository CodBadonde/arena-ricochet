# Audio credits

Every sound effect and music loop in this folder was synthesised from scratch by
`tools/audio/generate_audio.py` (numpy oscillators, noise and filters). No
samples, recordings or third-party sound packs are used, so there are no
licence terms to follow and the audio can ship in a commercial build.

To change a sound, edit the matching `sfx_*` or `music_*` function in the script
and run `python3 tools/audio/generate_audio.py [name ...]` (needs numpy and
ffmpeg with libvorbis). Godot re-imports the .ogg files on the next editor open.

| File | Used for |
|---|---|
| ui_click, ui_back, ui_select, ui_confirm | Buttons, back, picking an option, START/PLAY |
| launch, aim_tick | Launching; power ticks while aiming |
| hit_light, hit_heavy | Token-to-token impacts |
| wall, bumper | Wall and obstacle hits; the bouncy centre bumper |
| ko | Knockout |
| smash | Extra weight under the biggest hits |
| ko_final, triumph | The last knockout of a match; the winner's moment |
| count, go | Countdown beeps and GO |
| reward, reward_big | A small prize; a new fighter, rank, title or border, and the rarer crate prizes |
| coins | Coins landing in your balance |
| challenge_done | A challenge finished in the last match |
| level_up, mastery_up | A new level, or a new mastery level, on the results screen |
| trophies, mvp | Trophies counting up; the MVP ribbon landing |
| victory, defeat | Results screen stings |
| music_menu (100 bpm, 8 bars) | Menu, character select |
| music_battle (128 bpm, 16 bars) | Matches |
| tt_land, tt_pop, tt_tumble, tt_push | Daily side game: a token landing, smashing, a pile falling, the wall moving in |
| music_tumble (122 bpm, 12 bars) | Daily side game |
