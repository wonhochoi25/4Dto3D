extends "res://game/presentation/contact_diagram_base.gd"
func _draw()->void:
	super()
	if world==null: return
	var font:=ThemeDB.fallback_font
	draw_string(font,Vector2(16,46),"Touch the dot" if practice_square else "Light the contact to open the gate" if world.contact_probes().size()==1 else "Light BOTH contacts to open the gate",HORIZONTAL_ALIGNMENT_LEFT,-1,14,Color("abcad8"))
	for i in range(world.contact_probes().size()):
		var color:=Color("6aef9b") if world.lamps[i] else Color("ffaf80")
		var y:=126.0+float(world.contact_probes()[i])*51.0 if practice_display else 69.0 if i==0 else 191.0
		draw_string(font,Vector2(160,y),"Target" if practice_square else "%s · %sW" % ["A" if i==0 else "B","%+.2f" % world.contact_probes()[i]],HORIZONTAL_ALIGNMENT_LEFT,-1,15,color)
