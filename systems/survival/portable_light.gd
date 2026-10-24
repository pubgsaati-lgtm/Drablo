extends RefCounted
const MAX_FUEL=1800.0
var state
func configure(model) -> void:
	state=model
static func defaults() -> Dictionary:
	return {'version':1,'mode':'none','lit':false,'torch_fuel':0.0,'lantern_fuel':0.0}
static func validate(data: Variant) -> bool:
	if not data is Dictionary or not data.has_all(['version','mode','lit','torch_fuel','lantern_fuel']): return false
	if not (data.version is int or data.version is float) or data.version!=1 or not data.mode in ['none','torch','lantern'] or not data.lit is bool: return false
	for key in ['torch_fuel','lantern_fuel']:
		if not (data[key] is int or data[key] is float) or not is_finite(float(data[key])) or data[key]<0 or data[key]>MAX_FUEL: return false
	if data.lit and (data.mode=='none' or data[data.mode+'_fuel']<=0): return false
	return true
func status() -> Dictionary:
	var data=state.quest_flags.get('lighting',defaults())
	return data.duplicate(true) if validate(data) else defaults()
func commit(data: Dictionary,notify: bool=true) -> void:
	state.quest_flags.lighting=data
	if notify: state.changed.emit()
func owned_lantern() -> bool:
	for item in state.bag.items.values():
		if item.definition_id=='lantern' and item.durability>0: return true
	return false
func toggle(mode: String='torch') -> bool:
	if not mode in ['torch','lantern'] or state.hp<=0: return false
	var data=status()
	if data.lit and data.mode==mode:
		data.lit=false; commit(data); return true
	if data[mode+'_fuel']<=0 or (mode=='lantern' and not owned_lantern()): return false
	data.mode=mode; data.lit=true; commit(data); return true
func refuel(mode: String) -> bool:
	if not mode in ['torch','lantern'] or state.hp<=0 or (mode=='lantern' and not owned_lantern()): return false
	var data=status()
	var amount=300.0 if mode=='torch' else 600.0
	var key=mode+'_fuel'
	# Never consume a full fuel item for a reservoir that cannot hold it.
	if data[key]+amount>MAX_FUEL: return false
	var required='torch' if mode=='torch' else 'lamp_oil'
	for id in state.bag.items:
		var item=state.bag.items[id]
		if item.definition_id!=required or item.location!='bag' or item.locked: continue
		item.quantity-=1
		if item.quantity<=0: state.bag.items.erase(id)
		data[key]+=amount; commit(data); return true
	return false
func tick(delta: float,exposure: Dictionary={}) -> void:
	if not is_finite(delta) or delta<=0: return
	var data=status()
	if not data.lit: return
	if state.hp<=0 or (data.mode=='lantern' and not owned_lantern()):
		data.lit=false; commit(data); return
	var rain=exposure.get('precipitation',0.0)
	if data.mode=='torch' and (rain is float or rain is int):
		if float(rain)>0.25 and not exposure.get('indoors',false) and not exposure.get('snow',false):
			data.lit=false; commit(data); return
	var key=data.mode+'_fuel'
	data[key]=maxf(0,float(data[key])-minf(delta,86400))
	if data[key]<=0: data.lit=false
	commit(data,not data.lit)
func energy() -> float:
	var data=status()
	if not data.lit or state.hp<=0 or (data.mode=='lantern' and not owned_lantern()): return 0.0
	var base=0.8 if data.mode=='torch' else 1.0
	return base*clampf(float(data[data.mode+'_fuel'])/15.0,0.15,1.0)
