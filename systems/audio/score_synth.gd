extends RefCounted
## Original four-bar arrangements rendered from additive string, brass and choir voices.
const RATE = 22050
const THEMES = {
 "village":{"bpm":84.0,"roots":[45,41,48,43],"melody":[69,72,76,72,68,72,75,72,67,72,76,79,74,71,67,71]},
 "forest":{"bpm":104.0,"roots":[40,43,38,42],"melody":[64,67,71,74,67,70,74,77,62,65,69,72,66,69,73,69]},
 "crypt":{"bpm":60.0,"roots":[38,39,34,37],"melody":[62,0,65,69,63,0,66,70,58,61,65,0,61,64,68,0]},
 "boss":{"bpm":120.0,"roots":[38,38,34,37],"melody":[62,69,65,74,62,65,69,77,58,65,61,70,61,68,64,73]}
}
static func frequency(note: int) -> float: return 440.0*pow(2.0,(note-69)/12.0)
static func render(theme: String) -> AudioStreamWAV:
	var song: Dictionary = THEMES.get(theme,THEMES.village)
	var beat: float=60.0/song.bpm
	# Eight bars: repeat the motif with melody one octave lower on the second pass.
	var duration: float=beat*32
	var count=int(duration*RATE)
	var pcm=PackedByteArray(); pcm.resize(count*2)
	var rng=RandomNumberGenerator.new(); rng.seed=theme.hash()+501
	for i in range(count):
		var t=float(i)/RATE
		var b=t/beat
		var bar=int(b/4)%4
		var root:int=song.roots[bar]
		var chord_time=fmod(b,4.0)/4.0
		var strings=0.0; var choir=0.0
		for interval in [0,3,7]:
			var hz=frequency(root+interval+12)
			var p=TAU*hz*t
			strings+=(sin(p)+.32*sin(2*p)+.16*sin(3*p)+.08*sin(5*p))*.045
			choir+=(sin(p*.5)+.22*sin(p*1.5)+.12*sin(p*2.5))*.035
		var chord_env=minf(1.0,chord_time*12)*minf(1.0,(1-chord_time)*10)
		var note:int=song.melody[int(b)%16]
		var note_age=fmod(b,1.0)
		var brass=0.0
		if note>0:
			var hz=frequency(note-(12 if b>=16 else 0))
			var p=TAU*hz*t
			brass=(sin(p)+.4*sin(p*2)+.2*sin(p*3))*.085*minf(1,note_age*14)*pow(1-note_age,1.5)
		var drum_age=fmod(t,beat)
		var kick=sin(TAU*(48*drum_age+2*(1-exp(-drum_age*20))))*exp(-drum_age*18)*.18
		var noise=rng.randf_range(-1,1)
		var drum=noise*exp(-drum_age*32)*(.07 if int(b)%2==1 else .02)
		if theme=="crypt": kick*=.35; drum*=.3; brass*=.6
		if theme=="boss": kick*=1.5; drum*=1.6
		var sample=(strings+choir)*chord_env+brass+kick+drum
		var edge=minf(1,minf(t,duration-t)*20)
		pcm.encode_s16(i*2,int(clampf(sample*edge,-.95,.95)*32767))
	var wave=AudioStreamWAV.new(); wave.format=AudioStreamWAV.FORMAT_16_BITS; wave.mix_rate=RATE; wave.data=pcm
	wave.loop_mode=AudioStreamWAV.LOOP_FORWARD; wave.loop_begin=0; wave.loop_end=count
	return wave
