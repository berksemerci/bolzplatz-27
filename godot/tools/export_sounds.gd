# SPDX-License-Identifier: GPL-2.0-or-later
extends SceneTree
## Writes every sound of the game as a .wav file, to listen to them outside
## the game. The sounds are made in code (see audio/sound_bank.gd); this is
## the way to hear what a change to a recipe did.
##
## Run it from the godot folder, with the folder to write to:
##
##   godot --headless --path . --script res://tools/export_sounds.gd -- <folder>
##
## It also prints each sound's length, its loudest sample and its average
## level (RMS), both in decibels below full scale.

func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty():
		print("Usage: godot --headless --path . --script res://tools/export_sounds.gd -- <folder>")
		quit(1)
		return
	var folder := args[0]
	if DirAccess.make_dir_recursive_absolute(folder) != OK:
		print("Cannot create the folder %s" % folder)
		quit(1)
		return
	var started := Time.get_ticks_msec()
	var bank := SoundBank.new()
	print("Built %d sounds in %d ms." % [SoundBank.SOUNDS.size(), Time.get_ticks_msec() - started])
	print("%-16s %8s %7s %9s %9s  %s" % ["sound", "seconds", "rate", "peak dB", "RMS dB", ""])
	var failed := false
	for sound in SoundBank.SOUNDS:
		var wav := bank.stream(sound)
		var buf := bank.samples(sound)
		var peak := 0.0
		var squares := 0.0
		for value in buf:
			peak = maxf(peak, absf(value))
			squares += value * value
		var rms := sqrt(squares / maxi(1, buf.size()))
		var looped := wav.loop_mode != AudioStreamWAV.LOOP_DISABLED
		print("%-16s %8.2f %7d %9.1f %9.1f  %s" % [sound, wav.get_length(), wav.mix_rate,
				linear_to_db(peak), linear_to_db(rms), "loop" if looped else ""])
		if wav.save_to_wav(folder.path_join("%s.wav" % sound)) != OK:
			print("Cannot write %s.wav" % sound)
			failed = true
	print("Written to %s" % folder)
	quit(1 if failed else 0)
