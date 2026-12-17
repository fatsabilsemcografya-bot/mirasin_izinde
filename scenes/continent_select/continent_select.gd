# YZ desteğiyle oluşturuldu (OpenAI Codex).
extends Control

const COUNTRY_SCENE := "res://scenes/country_select/country_select.tscn"
const ROOM_SCENE := "res://scenes/home/home.tscn"
var TITLE_FONT: Font:
	get: return JournalTheme.TITLE
const LABEL_POINTS := {
	"kuzey_amerika": Vector2(-102, 44),
	"guney_amerika": Vector2(-58, -21),
	"avrupa": Vector2(14, 54),
	"afrika": Vector2(21, 10),
	"asya": Vector2(92, 47),
	"okyanusya": Vector2(134, -25),
	"antarktika": Vector2(-17, -77),
	"acik_deniz": Vector2(31, -48),
}

var _badges: Dictionary = {}
@onready var map: WorldMap = $Map


func _ready() -> void:
	JournalTheme.apply_tables(self)
	Hud.show_bar(true)
	$Back.pressed.connect(func(): Gecis.git(ROOM_SCENE))
	for continent in ContentDB.continents:
		var id: String = continent["id"]
		var badge := Button.new()
		badge.text = str(continent["name"]) + "  ›"
		badge.add_theme_font_override("font", TITLE_FONT)
		badge.add_theme_font_size_override("font_size", 20)
		badge.add_theme_stylebox_override("normal", _badge_style(Color("#1e4c4a")))
		badge.add_theme_stylebox_override("hover", _badge_style(Color("#28675f")))
		badge.add_theme_stylebox_override("pressed", _badge_style(Color("#163837")))
		badge.disabled = not continent.get("open", true) or not ContentDB.countries.any(
			func(country): return country["continent"] == id and ContentDB.is_country_enabled(country["id"]))
		badge.pressed.connect(_open_continent.bind(id))
		map.add_child(badge)
		_badges[id] = badge
	map.resized.connect(_place_badges)
	_place_badges.call_deferred()


func _badge_style(color: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(16)
	style.set_border_width_all(2)
	style.border_color = Color("#c9a46e")
	style.content_margin_left = 15
	style.content_margin_right = 15
	style.content_margin_top = 8
	style.content_margin_bottom = 8
	style.shadow_color = Color("#10252e91")
	style.shadow_size = 4
	return style


func _place_badges() -> void:
	for id in _badges:
		var badge: Button = _badges[id]
		var fallback: Array = ContentDB.get_continent(id)["map_pos"]
		var point := Vector2(float(fallback[0]), float(fallback[1])) * map.size
		if LABEL_POINTS.has(id):
			point = map.lonlat_to_local(LABEL_POINTS[id])
		badge.reset_size()
		badge.position = (point - badge.size / 2.0).clamp(Vector2(7, 7), map.size - badge.size - Vector2(7, 7))


func _open_continent(id: String) -> void:
	GameState.atlas_continent_id = id
	Gecis.git(COUNTRY_SCENE)
