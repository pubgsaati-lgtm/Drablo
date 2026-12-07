extends Node
## A single integrated heartbeat phase drives both ECG and one full breath per four beats.
var config: Dictionary
var fear := 0.0
var bpm := 65.0
var heart_phase := 0.0
var breath_phase := 0.0
var breath_count := 0
var heartbeat: AudioStreamPlayer
var heartbeat_count := 0
var breathing: AudioStreamPlayer
var recorded_breath := false
var normal_breath: AudioStream
var fast_breath: AudioStream
var fast_active := false
var breath_gain := 1.0
var hud: Control
var label: Label
var points := PackedVector2Array()
var sample_clock := 0.0

class Trace extends Control:
    var runtime: Node
    func _draw() -> void:
        draw_style_box(_background(), Rect2(Vector2.ZERO,size))
        for y in range(16,80,16): draw_line(Vector2(8,y),Vector2(230,y),Color(0.5,0.12,0.12,0.2))
        if runtime.points.size()>1: draw_polyline(runtime.points,Color(1,0.18,0.22),1.5,true)
    func _background() -> StyleBoxFlat:
        var style:=StyleBoxFlat.new();style.bg_color=Color(0.06,0.02,0.025,0.72)
        style.set_corner_radius_all(6)
        return style

func configure(settings: Dictionary) -> void:
    config=settings.duplicate(true)
    bpm=float(config.rest_bpm)

func _ready() -> void:
    heartbeat=AudioStreamPlayer.new();add_child(heartbeat)
    heartbeat.stream=load_breath(str(config.get("heartbeat_file", "res://assets/audio/recorded/heartbeat.wav")))
    if heartbeat.stream==null:heartbeat.stream=synthetic_heartbeat()
    breathing=AudioStreamPlayer.new();add_child(breathing)
    breathing.stream=load_breath(str(config.breath_file))
    recorded_breath = breathing.stream != null
    normal_breath = breathing.stream
    fast_breath = load_breath(str(config.get("breath_fast_file", "")))
    breathing.finished.connect(func():
        if recorded_breath and config.fear_enabled: play_breath()
    )
    if breathing.stream==null: breathing.stream=synthetic_breath()
    var layer:=CanvasLayer.new();layer.layer=8;add_child(layer)
    hud=Trace.new();hud.runtime=self;hud.mouse_filter=Control.MOUSE_FILTER_IGNORE
    hud.position=Vector2(24,220);hud.size=Vector2(240,100);layer.add_child(hud)
    label=Label.new();label.position=Vector2(12,74);label.add_theme_font_size_override("font_size",13);hud.add_child(label)
    label.add_theme_color_override("font_color",Color(1,0.3,0.32))
    hud.visible=bool(config.fear_enabled)
    if config.fear_enabled: play_breath()

func add_fear(amount: float) -> void:
    if config.fear_enabled: fear=clampf(fear+amount,0,1)

func advance(delta: float) -> void:
    fear=maxf(0,fear-float(config.fear_decay)*delta)
    bpm=lerpf(bpm,lerpf(float(config.rest_bpm),float(config.panic_bpm),fear),1-exp(-delta*3))
    var beats:=delta*bpm/60.0
    # Trigger on the ECG main peak (phase .2), including wrap-around.
    if floor(heart_phase+beats-0.2)>floor(heart_phase-0.2):
        play_heartbeat()
    heart_phase=fmod(heart_phase+beats,1.0)
    breath_phase+=beats/float(config.beats_per_breath)
    if breath_phase>=1.0 and not recorded_breath:
        breath_phase=fmod(breath_phase,1.0)
        play_breath()
    # Continuously match the clip duration to the same phase clock used by the ECG.
    if breathing!=null and breathing.stream!=null:
        breathing.pitch_scale=1.0 if recorded_breath else maxf(0.01,breathing.stream.get_length()*bpm/(60.0*float(config.beats_per_breath)))
        if normal_breath != null and fast_breath != null:
            var desired := fast_active
            if bpm >= 105.0: desired = true
            elif bpm <= 90.0: desired = false
            breath_gain = move_toward(breath_gain, 0.0 if desired != fast_active else 1.0, delta * 5.0)
            if desired != fast_active and breath_gain <= 0.001:
                fast_active = desired
                breathing.stop()
                breathing.stream = fast_breath if fast_active else normal_breath
                play_breath()
        breathing.volume_db=float(config.breath_volume)+fear*7.0+linear_to_db(maxf(breath_gain,0.0001))

func _process(delta: float) -> void:
    if not config.fear_enabled:return
    advance(delta)
    label.text="NABIZ  %03d BPM" % roundi(bpm)
    sample_clock+=delta
    if sample_clock>=1.0/60.0:
        sample_clock=0
        for i in points.size(): points[i].x-=2
        if points.size()>0 and points[0].x<10: points.remove_at(0)
        var pulse:=exp(-pow((heart_phase-.2)/.025,2))*29-exp(-pow((heart_phase-.26)/.035,2))*13+exp(-pow((heart_phase-.55)/.09,2))*5
        points.append(Vector2(228,43-pulse))
        hud.queue_redraw()

func play_heartbeat() -> void:
    if not config.fear_enabled:return
    heartbeat_count+=1
    if is_instance_valid(heartbeat):
        heartbeat.volume_db=float(config.get("heartbeat_volume",-24.0))
        heartbeat.pitch_scale=maxf(1.0,heartbeat.stream.get_length()*bpm/54.0)
        heartbeat.play()

static func synthetic_heartbeat() -> AudioStreamWAV:
    var rate:=22050
    var bytes:=PackedByteArray();bytes.resize(int(rate*0.28)*2)
    for i in bytes.size()/2:
        var t:=float(i)/float(rate)
        var sample:=0.0
        for offset in [0.0,0.12]:
            var u:float=t-offset
            if u>=0:
                var envelope:=sin(minf(u/0.012,1.0)*PI/2)*exp(-u*42.0)
                sample+=(sin(TAU*75.0*u)*0.65+sin(TAU*150.0*u)*0.35)*envelope*(1.4 if offset==0.0 else 0.9)
        bytes.encode_s16(i*2,int(clampf(sample,-1,1)*32767))
    var clip:=AudioStreamWAV.new()
    clip.format=AudioStreamWAV.FORMAT_16_BITS;clip.mix_rate=rate;clip.data=bytes
    return clip

func play_breath() -> void:
    breath_count+=1
    if breathing!=null and breathing.stream!=null:
        breathing.pitch_scale=1.0 if recorded_breath else maxf(0.01,breathing.stream.get_length()*bpm/(60.0*float(config.beats_per_breath)))
        breathing.volume_db=float(config.breath_volume)+fear*7
        breathing.play()

static func load_breath(path: String) -> AudioStream:
    if path.is_empty() or not FileAccess.file_exists(path):return null
    var stream: AudioStream
    if ResourceLoader.exists(path):stream=load(path) as AudioStream
    if stream==null:
        match path.get_extension().to_lower():
            "wav":stream=AudioStreamWAV.load_from_file(path)
            "ogg":stream=AudioStreamOggVorbis.load_from_file(path)
            "mp3":
                stream=AudioStreamMP3.new();stream.data=FileAccess.get_file_as_bytes(path)
    if stream!=null:
        stream=stream.duplicate()
        if stream is AudioStreamWAV:stream.loop_mode=AudioStreamWAV.LOOP_DISABLED
        elif stream is AudioStreamOggVorbis or stream is AudioStreamMP3:stream.loop=false
    return stream

static func synthetic_breath() -> AudioStreamWAV:
    var bytes:=PackedByteArray();bytes.resize(44100*2*4)
    var rng:=RandomNumberGenerator.new();rng.seed=91
    var filtered:=0.0
    var samples := PackedFloat32Array()
    samples.resize(44100*4)
    var peak := 0.0
    for i in 44100*4:
        var t:=float(i)/44100.0
        filtered=filtered*.86+rng.randf_range(-1,1)*.14
        var envelope:=pow(maxf(0,sin(t*PI/2)),1.8)*.28 if t<2 else pow(maxf(0,sin((t-2)*PI/2)),1.5)*.19
        samples[i] = filtered*envelope
        peak = maxf(peak, absf(samples[i]))
    var gain := 0.9 / maxf(peak, 0.001)
    for i in samples.size():
        bytes.encode_s16(i*2,int(samples[i]*gain*32767))
    var clip:=AudioStreamWAV.new();clip.format=AudioStreamWAV.FORMAT_16_BITS;clip.mix_rate=44100;clip.data=bytes
    return clip

func _exit_tree() -> void:
    if is_instance_valid(heartbeat):
        heartbeat.stop()
        heartbeat.stream=null
    if is_instance_valid(breathing):
        breathing.stop()
        breathing.stream=null
