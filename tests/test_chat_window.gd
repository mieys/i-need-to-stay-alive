extends Node

## Madde 499: masaüstü sohbet penceresi (chat_window.gd) + emoji jetonları (chat_emoji.gd) + balon (chat_bubble.gd).

const ChatEmoji: GDScript = preload("res://scripts/chat_emoji.gd")
const ChatWindow: GDScript = preload("res://scripts/chat_window.gd")
const ChatBubble: GDScript = preload("res://scripts/chat_bubble.gd")
const F: Font = preload("res://assets/fonts/m5x7.ttf")


func test_emojis_removed_tokens_stay_text() -> void:
	assert(ChatEmoji.LIST.is_empty())
	var seg: Array = ChatEmoji.segments(":gul: selam :kalp:")
	assert(seg == [["t", ":gul: selam :kalp:"]], str(seg))
	assert(ChatEmoji.normalize(":) naber <3") == ":) naber <3")


func test_wrap_keeps_words_whole_and_fits() -> void:
	var text := "bu tarafa gelin yardim edin cok yaratik var hemen kosun arkadaslar acele edin"
	var lines: PackedStringArray = ChatEmoji.wrap(text, F, 32, ChatWindow.MAX_TEXT, 3.0, 6)
	assert(lines.size() >= 2)
	assert(" ".join(lines) == text, "metin bozulmamali")
	for l: String in lines:
		assert(ChatEmoji.measure(l, F, 32, 3.0) <= ChatWindow.MAX_TEXT + 0.01, "satir tasti: %s" % l)


func test_window_shows_last_four_idle_and_six_typing() -> void:
	var w: Control = ChatWindow.new()
	add_child(w)
	for i in 8:
		w.call("add_message", "Oyuncu%d" % i, "mesaj %d :gul:" % i, 2, Color.WHITE)
	assert((w.call("visible_entries") as Array).size() == ChatWindow.SHOW_IDLE)
	w.call("set_typing", true)
	var vis: Array = w.call("visible_entries")
	assert(vis.size() == ChatWindow.SHOW_TYPING)
	assert(str(vis[-1]["name"]) == "Oyuncu7", "en yeni en altta")
	var h: float = 0.0
	for e: Dictionary in vis:
		h += ChatWindow.block_h(e)
		assert(ChatWindow.box_w(e) <= ChatWindow.W - ChatWindow.BOX_X + 0.01, "kutu pencereden tasti")
	assert(h + (vis.size() - 1) * ChatWindow.GAP <= ChatWindow.BLOCKS_MAX_H + 0.01)
	w.queue_free()


func test_gift_line_names_both_players() -> void:
	var w: Control = ChatWindow.new()
	add_child(w)
	w.call("add_gift", "Kerem", Color.RED, "Mira", Color.BLUE, 50)
	var e: Dictionary = (w.get("entries") as Array)[-1]
	assert(e["kind"] == "gift" and e["from"] == "Kerem" and e["to"] == "Mira" and int(e["amount"]) == 50)
	assert(str((e["lines"] as PackedStringArray)[0]).contains("50"))
	w.queue_free()


func test_no_emoji_button_in_chat() -> void:
	var w: Control = ChatWindow.new()
	add_child(w)
	var le := LineEdit.new()
	add_child(le)
	w.call("attach_input", le)
	w.call("set_typing", true)
	assert(w.get_node_or_null("EmojiButton") == null and w.get_node_or_null("EmojiPicker") == null)
	assert(not bool(w.call("is_picker_open")))
	w.queue_free()
	le.queue_free()


func test_debug_panel_hides_chat_unless_typing() -> void:
	var hud: Node = (load("res://scripts/hud.gd") as GDScript).new()
	hud.call("_create_chat_ui")
	hud.call("_setup_debug_mode")
	var panel: Control = (hud.get("_chat_layer") as CanvasLayer).get_node("ChatPanel")
	var menu: Control = hud.get("_debug_menu")
	var input: LineEdit = hud.get("_chat_input")
	menu.visible = true
	hud.call("_refresh_chat_cover")
	assert(not panel.visible, "debug acikken sohbet gizli")
	input.visible = true
	hud.call("_refresh_chat_cover")
	assert(panel.visible, "yazarken sohbet gorunur")
	input.visible = false
	menu.visible = false
	hud.call("_refresh_chat_cover")
	assert(panel.visible, "debug kapaninca sohbet geri gelir")
	hud.free()


func test_bubble_sizes_box() -> void:
	var b: Node2D = ChatBubble.new()
	add_child(b)
	b.call("show_message", "geliyorum hemen")
	var box: Rect2 = b.get("_box")
	assert(box.size.x > 0.0 and box.end.y <= ChatBubble.BUBBLE_BOTTOM_Y - ChatBubble.TAIL_H + 0.01)
	assert((b.get("_lines") as PackedStringArray)[0] == "geliyorum hemen")
	b.queue_free()
