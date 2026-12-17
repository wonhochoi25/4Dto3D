extends RefCounted
const WORLDS={"relay":preload("res://game/levels/relay/world.gd"),"pip":preload("res://game/levels/pip/world.gd"),"missing_span":preload("res://game/levels/missing_span/world.gd"),"projected_relay":preload("res://game/levels/projected_relay/world.gd")}
const SCENES={"relay":"res://game/levels/relay/relay.tscn","pip":"res://game/levels/pip/pip.tscn","missing_span":"res://game/levels/missing_span/missing_span.tscn","projected_relay":"res://game/levels/projected_relay/projected_relay.tscn"}
static func create(id:String)->RefCounted: return WORLDS[id].new()
static func save_path(id:String)->String: return "user://folded_relay_v1.cfg" if id=="relay" else "user://%s_unified_v1.cfg" % id
