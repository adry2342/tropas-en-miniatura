extends Node2D
const Rig = preload("res://Scripts/Troops/troop_rig.gd")
func _ready() -> void:
	add_child(BattlefieldBackground.new())
	var ids := [6729,40386,7896,10643,25156,11565]
	var size := get_viewport_rect().size
	for i in 6:
		var actor := Rig.new()
		add_child(actor)
		actor.configure(size.y * 0.39,false,false,ids[i],"",i%2==0)
		actor.position = size * Vector2((i%3+0.5)/3.0,0.26 if i<3 else 0.73)
		actor.start_cheer()
		actor.cheer(1,0.0,0.2,false)
	if "--portrait-check" in OS.get_cmdline_user_args():
		await RenderingServer.frame_post_draw
		var shot := get_viewport().get_texture().get_image()
		shot.resize(840,roundi(840.0*shot.get_height()/shot.get_width()))
		shot.save_png(OS.get_environment("TEMP").path_join("troop_faces_verify.png"))