extends CanvasLayer
## Autoload ("CommentPanel"). Rate-us and the public comment wall in one place —
## everyone who plays sees the same list and the same running average, because
## it lives in Supabase rather than on this machine (see comment_board.gd).
##
## Rows are rebuilt from scratch on every open, since the whole point is that
## other people have posted since you last looked.

const COLOR_NAME := Color(0.0, 0.898, 1.0)
const COLOR_BODY := Color(0.9, 0.91, 0.94)
const COLOR_MUTED := Color(0.62, 0.68, 0.82)
const COLOR_BAD := Color(1.0, 0.239, 0.506)
const COLOR_GOOD := Color(0.24, 1.0, 0.65)
const COLOR_STAR := Color(1.0, 0.714, 0.153)

const StarStrip := preload("res://scripts/ui/star_strip.gd")

@onready var _panel: Control = %Panel
@onready var _list: VBoxContainer = %CommentList
@onready var _name_edit: LineEdit = %NameEdit
@onready var _body_edit: LineEdit = %BodyEdit
@onready var _status: Label = %Status
@onready var _post_button: Button = %PostButton
@onready var _my_stars: Control = %MyStars
@onready var _avg_stars: Control = %AvgStars
@onready var _avg_label: Label = %AvgLabel

var _font: FontFile

func _ready() -> void:
	_panel.visible = false
	_font = load("res://assets/fonts/BubblegumSans-Regular.ttf")
	CommentBoard.comments_loaded.connect(_on_comments_loaded)
	CommentBoard.load_failed.connect(_on_load_failed)
	CommentBoard.comment_posted.connect(_on_comment_posted)
	_body_edit.max_length = CommentBoard.MAX_BODY
	_name_edit.max_length = CommentBoard.MAX_NAME
	_body_edit.text_submitted.connect(func(_t: String): _on_post_pressed())
	_my_stars.tooltip_text = "Click a star to rate. Click it again to clear."

func open() -> void:
	# Reuse the name they already gave the leaderboard, so posting is one field.
	if _name_edit.text.strip_edges().is_empty():
		_name_edit.text = Leaderboard.pending_name
	_set_status("Loading comments...", COLOR_MUTED)
	_clear_list()
	_panel.visible = true
	CommentBoard.fetch()

func is_open() -> bool:
	return _panel.visible

func _on_back_pressed() -> void:
	_panel.visible = false

func _on_refresh_pressed() -> void:
	_set_status("Loading comments...", COLOR_MUTED)
	_clear_list()
	CommentBoard.fetch()

func _on_post_pressed() -> void:
	_post_button.disabled = true
	_set_status("Posting...", COLOR_MUTED)
	CommentBoard.post(_name_edit.text, _body_edit.text, _my_stars.value)

func _on_comment_posted(ok: bool, message: String) -> void:
	_post_button.disabled = false
	_set_status(message, COLOR_GOOD if ok else COLOR_BAD)
	if ok:
		_body_edit.text = ""
		_my_stars.value = 0
		CommentBoard.fetch()

func _on_load_failed(message: String) -> void:
	_set_status(message, COLOR_BAD)

func _on_comments_loaded(comments: Array) -> void:
	_clear_list()
	_show_average(CommentBoard.average_rating(comments))
	if comments.is_empty():
		_set_status("No comments yet — be the first.", COLOR_MUTED)
		return
	_set_status("%d comment%s" % [comments.size(), "" if comments.size() == 1 else "s"], COLOR_MUTED)
	for entry in comments:
		if entry is Dictionary:
			_list.add_child(_make_row(entry))

## The headline number. Stars round to the nearest whole one for the picture;
## the exact mean sits next to them so 4.4 and 4.6 aren't both just "four stars".
func _show_average(summary: Dictionary) -> void:
	var count := int(summary.get("count", 0))
	var average := float(summary.get("average", 0.0))
	if count == 0:
		_avg_stars.value = 0
		_avg_label.text = "No ratings yet"
		_avg_label.add_theme_color_override("font_color", COLOR_MUTED)
		return
	_avg_stars.value = int(round(average))
	_avg_label.text = "%.1f / 5  ·  %d rating%s" % [
		average, count, "" if count == 1 else "s"]
	_avg_label.add_theme_color_override("font_color", COLOR_STAR)

func _clear_list() -> void:
	for child in _list.get_children():
		child.queue_free()

func _make_row(entry: Dictionary) -> Control:
	var row := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(1, 1, 1, 0.04)
	style.set_corner_radius_all(8)
	style.content_margin_left = 14.0
	style.content_margin_right = 14.0
	style.content_margin_top = 9.0
	style.content_margin_bottom = 9.0
	row.add_theme_stylebox_override("panel", style)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 3)
	row.add_child(box)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 10)
	box.add_child(header)

	var who := Label.new()
	who.text = str(entry.get("name", "anon"))
	if _font:
		who.add_theme_font_override("font", _font)
	who.add_theme_font_size_override("font_size", 18)
	who.add_theme_color_override("font_color", COLOR_NAME)
	header.add_child(who)

	# Only shown when they actually rated — an empty five-star outline on every
	# comment-only post would read as "rated zero".
	var score := int(entry.get("rating", 0))
	if score >= 1:
		var stars := StarStrip.new()
		stars.star_size = 15.0
		stars.interactive = false
		stars.value = score
		stars.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		header.add_child(stars)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(spacer)

	var when := Label.new()
	when.text = CommentBoard.format_date(str(entry.get("created_at", "")))
	when.add_theme_font_size_override("font_size", 13)
	when.add_theme_color_override("font_color", COLOR_MUTED)
	header.add_child(when)

	var body := Label.new()
	body.text = str(entry.get("body", ""))
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.custom_minimum_size = Vector2(560, 0)
	body.add_theme_font_size_override("font_size", 16)
	body.add_theme_color_override("font_color", COLOR_BODY)
	box.add_child(body)

	return row

func _set_status(text: String, color: Color) -> void:
	_status.text = text
	_status.add_theme_color_override("font_color", color)
