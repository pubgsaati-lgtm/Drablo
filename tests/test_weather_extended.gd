extends SceneTree
var failures=0
func check(ok:bool,label:String):
	print(("PASS: " if ok else "FAIL: ")+label)
	if not ok:failures+=1
func _initialize():call_deferred("run")
func run():
	var w=preload("res://systems/weather/weather_model.gd").new(9)
	check(w.definitions.has("hail") and w.definitions.has("electrical_storm"),"extended authored weather definitions")
	w.season="summer";w.biome="temperate"
	check(not w.set_weather("ice") and not w.set_weather("coldwave"),"summer lowlands exclude ice and cold waves")
	w.biome="mountain"
	check(w.set_weather("ice"),"mountain icing allowed")
	check(w.exposure().movement_multiplier<1 and w.exposure(true).movement_multiplier==1,"icing slows outdoors only")
	w.biome="temperate";w.season="autumn";w.set_weather("clear")
	var region={"climate":{"preferred_weather":"storm","temperature_offset":-2}}
	check(preload("res://systems/world/map_weather.gd").exposure(region,Vector2.ZERO,w).state=="clear","regional preference cannot cancel weather spell")
	var copy=preload("res://systems/weather/weather_model.gd").new()
	check(copy.restore(JSON.parse_string(JSON.stringify(w.serialize()))),"weather override survives save")
	w.tick(130);copy.tick(130);check(w.serialize()==copy.serialize(),"extended weather future sequence survives save")
	w.set_weather("hail");check(w.exposure().hail_damage>0 and w.exposure(true).hail_damage==0,"hail hazard blocked by shelter")
	region.id="test_region";region.biome="forest";w.configure_region(region);w.forced_seconds=0;w.state="rain"
	check(preload("res://systems/world/map_weather.gd").exposure(region,Vector2.ZERO,w).state=="rain","configured biome preference biases selection rather than replacing actual weather")
	var Overlay=preload("res://scenes/world/weather_overlay.gd")
	var visible=Overlay.new();var hidden=Overlay.new();root.add_child(visible);root.add_child(hidden)
	w.set_weather("electrical_storm");visible.model=w;hidden.model=w;hidden.intensity=0;hidden.particle_density=0;hidden.post_processing=false
	for i in range(24):visible.advance(1);hidden.advance(1)
	check(visible.lightning_count>0 and visible.lightning_count==hidden.lightning_count and visible._strike==hidden._strike,"graphics settings preserve lightning timing and positions")
	check(hidden.particles.is_empty(),"particle setting zero suppresses cosmetics only")
	visible.free();hidden.free()
	quit(1 if failures else 0)
