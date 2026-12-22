extends AudioStreamPlayer
## Each file is keyed by both the speaker and the exact caption. If a writer
## changes a line, captions remain available until the matching take exists.
const CAST=["You","Dystenvia","Iona","Mim","Sable","Vesper"]
var envelope=PackedFloat32Array()
var current_id=""
var available=false
var elapsed=0.0
var duration=0.0
var level=0.0

static func path_for(entry:Array)->String:
	if entry[0] not in CAST: return ""
	var id=(entry[0]+"|"+entry[1]).md5_text().left(16)
	return "res://story/voices/"+id+".wav"

func finish():
	stop()
	stream_paused=false
	stream=null
	envelope.clear()
	current_id=""
	available=false
	elapsed=0.0
	duration=0.0
	level=0.0

# Clear the last take first so a missing recording leaves the new caption silent.
func start_line(entry:Array):
	finish()
	var path=path_for(entry)
	if path.is_empty() or not ResourceLoader.exists(path): return
	var voice=load(path) as AudioStreamWAV
	if voice==null: return
	current_id=path
	available=true
	duration=voice.get_length()
	stream=voice
	# Measure loudness in 20 ms windows for mouth animation.
	if voice.format==AudioStreamWAV.FORMAT_16_BITS and not voice.stereo:
		var bytes=voice.data
		var stride=maxi(1,voice.mix_rate/50)
		for frame in range(0,bytes.size()/2,stride):
			var power=0.0
			var n=0
			for i in range(frame,mini(frame+stride,bytes.size()/2),6):
				var sample=bytes.decode_s16(i*2)/32768.0
				power+=sample*sample
				n+=1
			envelope.append(clampf(sqrt(power/maxi(n,1))*7.2,0,1))
	if DisplayServer.get_name()!="headless": play()

# Account for audio output latency so the jaw follows what the player hears.
func sample_mouth(dt):
	if not available: return -1.0
	elapsed+=dt
	var t=get_playback_position()+AudioServer.get_time_since_last_mix()-AudioServer.get_output_latency() if playing else elapsed
	var i=maxi(0,int(t*50))
	var amp=envelope[i] if i<envelope.size() else 0.0
	level=lerpf(level,amp,1.0-exp(-dt*32))
	return level

func progress():
	if not available: return 0.0
	return clampf((get_playback_position() if playing else elapsed)/maxf(0.1,duration),0,1)

