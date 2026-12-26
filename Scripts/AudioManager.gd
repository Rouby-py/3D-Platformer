extends Node

# Autoload "AudioManager": sound effects and music.
#
# jump / coin / footsteps are real audio files. Every other sound effect and all
# of the music is synthesised in code when the game starts (chiptune style),
# so the project needs no extra audio assets.
#   AudioManager.play("land")          -> one-shot sound effect
#   AudioManager.play_music("menu")    -> cross-fades to a music track
#
# To use a real song instead of the generated one, put an .ogg file at
# res://Assets/Audio/Music/<track>.ogg  (menu, green_isles, rust_works, storm_peak, ending)

# ---------- VARIABLES ---------- #

@onready var jump_sfx = $JumpSfx
@onready var coin_sfx = $CoinSfx

const SFX_RATE := 22050
const MUSIC_RATE := 16000
const MUSIC_VOLUME_DB := -9.0

# Music tracks: chords are semitone offsets from the root note (MIDI number)
const TRACKS := {
	"menu": {"bpm": 84, "root": 62, "lead": 2, "drums": 0, "density": 0.5, "seed": 3,
		"chords": [[0, 4, 7], [-3, 0, 4], [-5, -1, 2], [-3, 2, 5]]},
	"green_isles": {"bpm": 112, "root": 60, "lead": 3, "drums": 1, "density": 0.75, "seed": 11,
		"chords": [[0, 4, 7], [7, 11, 14], [9, 12, 16], [5, 9, 12]]},
	"rust_works": {"bpm": 100, "root": 57, "lead": 1, "drums": 2, "density": 0.6, "seed": 5,
		"chords": [[0, 3, 7], [5, 9, 12], [7, 10, 14], [3, 7, 10]]},
	"storm_peak": {"bpm": 128, "root": 52, "lead": 3, "drums": 2, "density": 0.85, "seed": 21,
		"chords": [[0, 3, 7], [-4, 0, 3], [-2, 2, 5], [-5, -1, 2]]},
	"ending": {"bpm": 92, "root": 60, "lead": 2, "drums": 1, "density": 0.55, "seed": 8,
		"chords": [[5, 9, 12], [7, 11, 14], [4, 7, 11], [9, 12, 16]]},
}

var sounds := {}                    # name -> AudioStreamWAV
var pool: Array[AudioStreamPlayer] = []
var pool_index := 0

var music_player: AudioStreamPlayer
var music_tracks := {}              # name -> AudioStream (rendered or loaded)
var render_tasks := {}              # name -> WorkerThreadPool task id
var current_track := ""
var music_tween: Tween

# ---------- SETUP ---------- #

func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS   # music keeps playing in the pause menu
	for i in 8:
		var player := AudioStreamPlayer.new()
		add_child(player)
		pool.append(player)
	music_player = AudioStreamPlayer.new()
	music_player.volume_db = MUSIC_VOLUME_DB
	add_child(music_player)
	_build_sfx()
	# Render every song on background threads so the game never freezes
	for track in ["menu", "green_isles", "rust_works", "storm_peak", "ending"]:
		_render_async(track)

func _exit_tree():
	for id in render_tasks.values():
		WorkerThreadPool.wait_for_task_completion(id)
	render_tasks.clear()

# ---------- SOUND EFFECTS ---------- #

func play(sound: String, pitch := 1.0, volume_db := 0.0):
	if not sounds.has(sound):
		return
	var player := pool[pool_index]
	pool_index = (pool_index + 1) % pool.size()
	player.stream = sounds[sound]
	player.pitch_scale = pitch
	player.volume_db = volume_db
	player.play()

func _build_sfx():
	sounds["land"] = _to_wav(_tone(0.12, 120, 50, 0, 0.8, 8.0, 0.3), SFX_RATE)
	sounds["hurt"] = _to_wav(_tone(0.4, 700, 110, 1, 0.25, 3.0), SFX_RATE)
	sounds["stomp"] = _to_wav(_tone(0.18, 220, 900, 3, 0.3, 5.0, 0.25), SFX_RATE)
	sounds["bounce"] = _to_wav(_tone(0.4, 160, 760, 0, 0.6, 3.0), SFX_RATE)
	sounds["crack"] = _to_wav(_tone(0.3, 180, 70, 1, 0.3, 6.0, 0.75), SFX_RATE)
	sounds["respawn"] = _to_wav(_tone(0.3, 300, 1200, 2, 0.35, 4.0), SFX_RATE)
	sounds["blip"] = _to_wav(_tone(0.035, 880, 880, 3, 0.12, 4.0), SFX_RATE)
	sounds["click"] = _to_wav(_tone(0.06, 600, 1000, 2, 0.35, 6.0), SFX_RATE)
	sounds["checkpoint"] = _to_wav(_notes([784, 988, 1175, 1568], [0.08, 0.08, 0.08, 0.4], 2, 0.4), SFX_RATE)
	sounds["unlock"] = _to_wav(_notes([523, 659, 784, 1047, 1319], [0.07, 0.07, 0.07, 0.07, 0.4], 3, 0.22), SFX_RATE)
	sounds["victory"] = _to_wav(_notes([523, 659, 784, 1047, 784, 1047],
			[0.12, 0.12, 0.12, 0.24, 0.12, 0.7], 3, 0.25), SFX_RATE)

# One note that slides from f0 to f1 Hz. wave: 0 sine, 1 square, 2 triangle, 3 pulse, noise_mix 0-1
func _tone(duration: float, f0: float, f1: float, wave: int, volume: float, decay: float, noise_mix := 0.0) -> PackedFloat32Array:
	var n := int(duration * SFX_RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var phase := 0.0
	for i in n:
		var t := float(i) / n
		phase += lerpf(f0, f1, t) / SFX_RATE
		var envelope := exp(-decay * t) * minf(1.0, i / 60.0) * minf(1.0, (n - i) / 60.0)
		var sample := _osc(wave, phase) * (1.0 - noise_mix) + _noise(i) * noise_mix
		out[i] = sample * envelope * volume
	return out

func _notes(freqs: Array, durations: Array, wave: int, volume: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for i in freqs.size():
		var decay := 2.5 if i == freqs.size() - 1 else 4.0
		out.append_array(_tone(durations[i], freqs[i], freqs[i], wave, volume, decay))
	return out

# ---------- MUSIC ---------- #

func play_music(track: String):
	if track == current_track:
		return
	current_track = track
	var file := "res://Assets/Audio/Music/%s.ogg" % track
	if ResourceLoader.exists(file):
		var stream = load(file)
		if stream is AudioStreamOggVorbis:
			stream.loop = true
		_start_stream(stream)
	elif music_tracks.has(track):
		_start_stream(music_tracks[track])
	elif not render_tasks.has(track):
		_render_async(track)
	# otherwise it is still rendering and starts in _on_track_rendered

func stop_music():
	current_track = ""
	_fade_music_to(null)

func _start_stream(stream: AudioStream):
	_fade_music_to(stream)

func _fade_music_to(stream: AudioStream):
	if music_tween:
		music_tween.kill()
	music_tween = create_tween()
	if music_player.playing:
		music_tween.tween_property(music_player, "volume_db", -40.0, 0.4)
	music_tween.tween_callback(_swap_stream.bind(stream))
	if stream:
		music_tween.tween_property(music_player, "volume_db", MUSIC_VOLUME_DB, 0.8)

func _swap_stream(stream: AudioStream):
	music_player.stop()
	music_player.stream = stream
	if stream:
		music_player.volume_db = -40.0
		music_player.play()

func _render_async(track: String):
	if not TRACKS.has(track) or render_tasks.has(track):
		return
	render_tasks[track] = WorkerThreadPool.add_task(_render_track.bind(track), false, "Render music " + track)

func _on_track_rendered(track: String, wav: AudioStreamWAV):
	if render_tasks.has(track):
		WorkerThreadPool.wait_for_task_completion(render_tasks[track])
		render_tasks.erase(track)
	music_tracks[track] = wav
	if track == current_track:
		_start_stream(wav)

# Runs on a worker thread. Builds an 8-bar loop: lead melody, bass, pad chords and drums.
func _render_track(track: String):
	var def: Dictionary = TRACKS[track]
	var beat: float = 60.0 / float(def["bpm"])
	var density: float = def["density"]
	var lead_wave: int = def["lead"]
	var drums: int = def["drums"]
	var eighth := int(beat * 0.5 * MUSIC_RATE)
	var bar := eighth * 8
	var chords: Array = def["chords"]
	var length := bar * 2 * chords.size()
	var buf := PackedFloat32Array()
	buf.resize(length)

	var rng := RandomNumberGenerator.new()
	rng.seed = def["seed"]
	# A 16-step motif (rhythm + contour) reused over every chord, so the melody sounds like a tune
	var rhythm := []
	var contour := []
	for step in 16:
		rhythm.append(step % 4 == 0 or rng.randf() < density)
		contour.append(rng.randi_range(0, 5))

	var root: int = def["root"]
	for c in chords.size():
		var chord: Array = chords[c]
		var chord_start := c * bar * 2
		# Pad: the whole chord, swelling over two bars
		for note in chord:
			_add_note(buf, chord_start, bar * 2, _midi(root + note), 0, 0.05, 2)
		# Bass: root and fifth on every beat
		for b in 8:
			var bass_note: int = chord[0] if b % 2 == 0 else chord[2]
			_add_note(buf, chord_start + b * eighth * 2, eighth * 2, _midi(root - 12 + bass_note), 2, 0.22, 0)
		# Lead melody
		for step in 16:
			if not rhythm[step]:
				continue
			var hold := 1
			while step + hold < 16 and not rhythm[step + hold] and hold < 3:
				hold += 1
			var k: int = contour[step]
			var note: int = chord[k % 3] + 12 * (k / 3) + 12
			if c == chords.size() - 1 and step >= 12:
				note = chord[0] + 12   # resolve at the end of the loop
			_add_note(buf, chord_start + step * eighth, eighth * hold, _midi(root + note), lead_wave, 0.1, 1)
		# Drums
		if drums > 0:
			for b in 8:
				var t := chord_start + b * eighth * 2
				if b % 2 == 0:
					_add_kick(buf, t)
				elif drums > 1:
					_add_noise(buf, t, int(0.12 * MUSIC_RATE), 0.12)
				_add_noise(buf, t + eighth, int(0.03 * MUSIC_RATE), 0.05)

	# Normalise
	var peak := 0.001
	for s in buf:
		peak = maxf(peak, absf(s))
	var gain := 0.8 / peak
	for i in length:
		buf[i] *= gain

	call_deferred("_on_track_rendered", track, _to_wav(buf, MUSIC_RATE, true))

# envelope: 0 = pluck (fast attack, decay), 1 = lead (short attack, sustain then release), 2 = pad swell
func _add_note(buf: PackedFloat32Array, start: int, length: int, freq: float, wave: int, volume: float, envelope: int):
	var n := buf.size()
	var inc := freq / MUSIC_RATE
	var phase := 0.0
	for i in length:
		var t := float(i) / length
		var env := 1.0
		if envelope == 0:
			env = minf(1.0, i / 40.0) * (1.0 - t)
		elif envelope == 1:
			env = minf(1.0, i / 80.0) * (1.0 - t * t * 0.8)
		else:
			env = sin(t * PI)
		phase += inc
		var index := (start + i) % n   # wraps so the loop is seamless
		buf[index] += _osc(wave, phase) * env * volume

func _add_kick(buf: PackedFloat32Array, start: int):
	var length := int(0.18 * MUSIC_RATE)
	var phase := 0.0
	for i in length:
		var t := float(i) / length
		phase += lerpf(130.0, 40.0, t) / MUSIC_RATE
		buf[(start + i) % buf.size()] += sin(phase * TAU) * (1.0 - t) * 0.35

func _add_noise(buf: PackedFloat32Array, start: int, length: int, volume: float):
	for i in length:
		var t := float(i) / length
		buf[(start + i) % buf.size()] += _noise(start + i) * (1.0 - t) * volume

# ---------- HELPERS ---------- #

static func _midi(note: int) -> float:
	return 440.0 * pow(2.0, (note - 69) / 12.0)

static func _osc(wave: int, phase: float) -> float:
	var p := phase - floorf(phase)
	if wave == 0:
		return sin(p * TAU)
	elif wave == 1:
		return 0.6 if p < 0.5 else -0.6
	elif wave == 2:
		return 4.0 * absf(p - 0.5) - 1.0
	else:
		return 0.6 if p < 0.25 else -0.6

# Cheap deterministic noise (thread safe, no RNG state)
static func _noise(i: int) -> float:
	var x := sin(float(i) * 12.9898) * 43758.5453
	return (x - floorf(x)) * 2.0 - 1.0

static func _to_wav(samples: PackedFloat32Array, rate: int, loop := false) -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(samples.size() * 2)
	for i in samples.size():
		data.encode_s16(i * 2, int(clampf(samples[i], -1.0, 1.0) * 32767.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.stereo = false
	wav.data = data
	if loop:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = samples.size()
	return wav
