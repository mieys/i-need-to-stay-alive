s=open('../../proto_20261222/golge_dugumu/oyun_cek.gd',encoding='utf-8').read()
i=s.index('	await _wait(12)\n	player.set("skill3_state"')
s=s[:i]
s=s.replace('func _run() -> void:\n	await process_frame\n','''func _swap(path: String, by: String, look: String) -> void:
	var g: GDScript = load(by) as GDScript
	g.set("look", look)
	_keep.append(load(path))
	g.take_over_path(path)
	_keep.append(g)


func _run() -> void:
	await process_frame
	var v: String = OS.get_environment("DKS_VAR")
	if v in ["A", "B", "C"]:
		_swap("res://scripts/assasin_knot.gd", "res://tools/proto_20261224/felix_ip/ip.gd", v)
	elif v in ["1", "2"]:
		_swap("res://scripts/fx_assasin_shadow_hit.gd", "res://tools/proto_20261224/felix_ip/kesik.gd", v)
''',1).replace('var _n := 0\n','var _n := 0\nvar _keep: Array = []\n',1).replace('Vector2(330, 300)','Vector2(230, 190)').replace('Vector2(0, 60)','Vector2(0, 10)')
s+='''	await _wait(12)
	if not v in ["1", "2", "0"]:
		player.set("skill3_state", "ready")
		player.set("skill3_timer", 0.0)
		player.call("_activate_skill3")
		var a: float = PI * 0.5
		var closed: int = -1
		for f in 330:
			a += 1.86 / 60.0
			_dir(Vector2.from_angle(roundf((a + PI * 0.5) / (PI / 4.0)) * PI / 4.0))
			await _wait(1)
			var k: Variant = player.get("_assasin_knot")
			if closed < 0 and is_instance_valid(k) and k.loop_count() > 0:
				closed = f
				print("SHOT halka f=%d icerde=%d" % [f, (k._loops[0]["caught"] as Array).size()])
			if f % 4 == 0:
				await _shot(player, "f=%d" % f)
			if closed >= 0 and f - closed > 70:
				break
	else:
		for e: Node2D in list:
			e.global_position = player.global_position + Vector2(randf_range(50, 330), randf_range(-45, 45))
		player.set("damage_bonus", 5.0)
		await _wait(2)
		player.set("skill_state", "ready")
		player.call("_activate_skill")
		print("SHOT durum=%s gorunmez=%s" % [player.get("skill_state"), player.get("is_invisible")])
		for f in 110:
			_dir(Vector2.RIGHT if f < 75 else Vector2.LEFT)
			await _wait(1)
			if f % 3 == 0:
				await _shot(player, "f=%d" % f)
	quit()
'''
open('cek.gd','w',encoding='utf-8',newline='\n').write(s)
p=open('../../proto_20261222/golge_dugumu/oyun_cek.ps1',encoding='utf-8').read()
p=p.replace('res://tools/proto_20261222/golge_dugumu/oyun_cek.gd','res://tools/proto_20261224/felix_ip/cek.gd').replace('golge_dugumu','felix_ip').replace('[string[]]$Vars = @("oyun")','[string[]]$Vars = @("oyun", "A", "B", "C", "0", "1", "2")').replace('$kare = Join-Path $env:TEMP "felix_ip_kare"\n','').replace('foreach ($v in $Vars) {\n','foreach ($v in $Vars) {\n	$kare = Join-Path $env:TEMP "felix_ip_$v"\n	New-Item -ItemType Directory -Force $kare | Out-Null\n').replace('New-Item -ItemType Directory -Force $fakeRoot, $kare','New-Item -ItemType Directory -Force $fakeRoot').replace("-First 60","-Last 6")
open('cek.ps1','w',encoding='utf-8',newline='\n').write(p)
