extends "res://tools/harita_secimi/harita_tur.gd"

## CANLILIK gece parıltısı turu: harita_tur.gd gibi, ama her görüntüden önce GeceParilti öğelerinin evresini "yanık" ana kaydırır
## (göz açık, iz ortada, ışık parlak); rastgele yanıp sönme yüzünden tek karede yakalanamayan süsleri görmek için.
## Kullanım: col_ada_tur.ps1 / bataklik_ada_tur.ps1 -Betik res://tools/canlilik/parilti_tur.gd -Saat 470 -Tam


func _shot(name: String) -> void:
	var p: Node = root.find_child("GeceParilti", true, false)
	if p != null:
		var t: float = float(p.get("_t"))
		for it: Dictionary in p.get("items"):
			var per: float = float(it.get("per", 1.0))
			match str(it["kind"]):
				"goz":
					it["off"] = fposmod(per * 0.12 - t, per)
				"iz":
					it["off"] = fposmod(2.6 - t, per)
				"isik":
					it["off"] = fposmod(per * 0.2 - t, per)
		p.set("_redraw_acc", 1.0)
		await process_frame
		await process_frame
	await super._shot(name)
