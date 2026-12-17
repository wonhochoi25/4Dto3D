extends RefCounted
const VERSION:=1
const PATH="user://folded_relay_v1.cfg"
static func write(path:String,world:RefCounted,mode:String)->Error:
	if world.transitioning: return ERR_BUSY
	var cfg:=ConfigFile.new(); var state:Dictionary=world.snapshot()
	if state.hold==world.Grip.Hold.RESIZE: state.hold=world.Grip.Hold.CARRY
	cfg.set_value("relay","experience",world.experience_id); cfg.set_value("relay","version",VERSION); cfg.set_value("relay","state",state); cfg.set_value("relay","mode",mode)
	return cfg.save(path)
static func read(path:String,world:RefCounted)->Dictionary:
	var cfg:=ConfigFile.new()
	if cfg.load(path)!=OK or cfg.get_value("relay","version",0)!=VERSION: return {}
	if cfg.get_value("relay","experience","relay")!=world.experience_id: return {}
	var state=cfg.get_value("relay","state",null)
	if not state is Dictionary: return {}
	if world.has_method("upgrade_save_state"): world.upgrade_save_state(state)
	for field in world.snapshot():
		if not state.has(field) or typeof(state[field])!=typeof(world.snapshot()[field]): return {}
	if not state.player.is_finite() or not state.key.is_finite() or not is_finite(state.scale): return {}
	if state.mode<0 or state.mode>3 or state.gravity!=world.Frame.priority_axis(state.mode): return {}
	if state.scale<0.5 or state.scale>1.05 or state.hold not in [0,2] or state.lamps.size()!=world.contact_probes().size(): return {}
	if state.cell<0 or state.cell>=world.level_titles.size() or state.section<0 or state.section>=world.level_titles.size(): return {}
	var before:Dictionary=world.snapshot(); world.restore(state)
	var blocked:bool=world.blocked(world.player,world.frame.half_size())
	world.restore(before)
	return {} if blocked else state
