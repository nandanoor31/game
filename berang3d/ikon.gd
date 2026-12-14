extends SceneTree
## Menggambar ikon aplikasi dari logo: godot -s ikon.gd

const Art := preload("res://art.gd")


func _init() -> void:
	var v := SubViewport.new()
	v.size = Vector2i(512, 512)
	v.transparent_bg = true
	v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	v.add_child(Art.make("logo", 512))
	root.add_child(v)
	for i in 6:
		await process_frame
	v.get_texture().get_image().save_png("res://icon.png")
	quit()
