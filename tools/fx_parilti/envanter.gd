extends SceneTree

## TÜM EFEKTLERE HAFİF PARILTI (2026-11-19) - envanter: scenes/ altındaki her fx_*.tscn örneklenir, görsel düğümleri sınıflanır:
##   uygun  = Sprite2D / AnimatedSprite2D, kendi (ya da ata) malzemesi YOK -> FxPixelGlow takılabilir
##   shader = kendi ShaderMaterial / CanvasItemMaterial'ı var (kullanıcı kararı: bunlara DOKUNULMAZ)
##   diger  = parçacık / Line2D / Polygon2D / _draw ile çizen betik (sprite malzemesi almaz)
## Betikler _ready'de düğüm üretebildiği için sahne ağaca eklenip 2 kare beklenir. Çıktı: tools/fx_parilti/out/envanter.txt
## Kullanım: Godot --headless --path . -s tools/fx_parilti/envanter.gd

func _initialize() -> void:
	_run.call_deferred()


func _visual_kind(n: Node) -> String:
	if n is Sprite2D or n is AnimatedSprite2D:
		var ci := n as CanvasItem
		var p: Node = ci
		while p is CanvasItem:
			var c := p as CanvasItem
			if c.material != null:
				return "shader"
			if not c.use_parent_material:
				break
			p = p.get_parent()
		return "uygun"
	if n is GPUParticles2D or n is CPUParticles2D or n is Line2D or n is Polygon2D:
		return "diger"
	return ""


func _run() -> void:
	await process_frame
	var holder := Node2D.new()
	root.add_child(holder)
	var lines := PackedStringArray()
	var d := DirAccess.open("res://scenes")
	var names: Array[String] = []
	for f: String in d.get_files():
		if f.begins_with("fx_") and f.ends_with(".tscn"):
			names.append(f)
	names.sort()
	var tally := {"tam_uygun": 0, "karisik": 0, "dokunulmaz": 0, "gorselsiz": 0}
	for f: String in names:
		var ps := load("res://scenes/" + f) as PackedScene
		if ps == null:
			continue
		var inst: Node = ps.instantiate()
		holder.add_child(inst)
		await process_frame
		if not is_instance_valid(inst):
			lines.append("gorselsiz|%s|hemen silindi" % f)
			continue
		var cnt := {"uygun": 0, "shader": 0, "diger": 0}
		var custom_draw := inst.get_script() != null and (inst.get_script() as Script).source_code.contains("func _draw(")
		for n: Node in [inst] + inst.find_children("*", "", true, false):
			var k := _visual_kind(n)
			if k != "":
				cnt[k] += 1
		var cls := "gorselsiz"
		if cnt["shader"] > 0 and cnt["uygun"] == 0:
			cls = "dokunulmaz"
		elif cnt["uygun"] > 0 and cnt["shader"] == 0 and cnt["diger"] == 0 and not custom_draw:
			cls = "tam_uygun"
		elif cnt["uygun"] > 0:
			cls = "karisik"
		elif custom_draw or cnt["diger"] > 0:
			cls = "gorselsiz" if not custom_draw and cnt["diger"] == 0 else "karisik"
		tally[cls] += 1
		lines.append("%s|%s|uygun=%d shader=%d diger=%d draw=%s" % [cls, f, cnt["uygun"], cnt["shader"], cnt["diger"], custom_draw])
		if is_instance_valid(inst):
			inst.queue_free()
		await process_frame
	lines.append("TOPLAM %s" % str(tally))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://tools/fx_parilti/out"))
	var fa := FileAccess.open("res://tools/fx_parilti/out/envanter.txt", FileAccess.WRITE)
	fa.store_string("\n".join(lines))
	fa.close()
	print("ENVANTER ", tally)
	quit()
