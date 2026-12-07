extends "res://game/relay/relay_diagram.gd"
func _draw()->void:
	super()
	if world==null: return
	var font:=ThemeDB.fallback_font
	draw_string(font,Vector2(16,46),"Light BOTH contacts to open the gate",HORIZONTAL_ALIGNMENT_LEFT,-1,14,Color("abcad8"))
	for i in range(2):
		var color:=Color("6aef9b") if world.lamps[i] else Color("ffaf80")
		var y:=69.0 if i==0 else 191.0
		draw_string(font,Vector2(160,y),"%s · %sW" % ["A" if i==0 else "B","−" if i==0 else "+"],HORIZONTAL_ALIGNMENT_LEFT,-1,15,color)
