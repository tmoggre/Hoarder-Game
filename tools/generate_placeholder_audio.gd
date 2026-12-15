extends SceneTree
## Writes placeholder sound effects as WAV files into assets/audio/.
## Run: godot --headless --path . --script res://tools/generate_placeholder_audio.gd

const MIX_RATE: int = 22050


func _init() -> void:
	_save(_click(), "res://assets/audio/dry_fire_click.wav")
	quit(0)


## A short dry click: two tiny decaying square pulses.
func _click() -> PackedByteArray:
	var data := PackedByteArray()
	var length: int = int(MIX_RATE * 0.06)
	for i: int in length:
		var t: float = float(i) / MIX_RATE
		var envelope: float = exp(-t * 120.0) + 0.6 * exp(-maxf(0.0, t - 0.025) * 160.0) * float(t > 0.025)
		var square: float = 1.0 if fmod(t * 1800.0, 1.0) < 0.5 else -1.0
		var sample: int = clampi(roundi(square * envelope * 0.5 * 32767.0), -32768, 32767)
		data.append(sample & 0xFF)
		data.append((sample >> 8) & 0xFF)
	return data


func _save(pcm: PackedByteArray, path: String) -> void:
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = MIX_RATE
	stream.stereo = false
	stream.data = pcm
	print("%s: %s" % [path, error_string(stream.save_to_wav(ProjectSettings.globalize_path(path)))])
