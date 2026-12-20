class_name UI
extends RefCounted
## Shared look for all menus: parchment panels with a wood border.

const PARCHMENT := Color("#f4e8c8")
const WOOD := Color("#6a4a2a")
const WOOD_LIGHT := Color("#a07848")
const INK := Color("#3a2a1a")
const HIGHLIGHT := Color("#f8d870")

static var _theme: Theme


static func box(bg: Color = PARCHMENT, border: Color = WOOD, width: int = 2, radius: int = 3) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(width)
	s.set_corner_radius_all(radius)
	s.content_margin_left = 6
	s.content_margin_right = 6
	s.content_margin_top = 3
	s.content_margin_bottom = 3
	return s


static func theme() -> Theme:
	if _theme:
		return _theme
	var t := Theme.new()
	t.default_font_size = 10
	t.set_color("font_color", "Label", INK)
	t.set_stylebox("panel", "Panel", box())
	t.set_stylebox("panel", "PanelContainer", box())
	t.set_stylebox("normal", "Button", box(PARCHMENT, WOOD_LIGHT, 1))
	t.set_stylebox("hover", "Button", box(Color("#fff4d8"), WOOD, 1))
	t.set_stylebox("pressed", "Button", box(HIGHLIGHT, WOOD, 2))
	t.set_stylebox("focus", "Button", box(Color(0, 0, 0, 0), Color("#d05a2a"), 2))
	t.set_stylebox("disabled", "Button", box(Color("#d8ccb0"), Color("#b8a888"), 1))
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		t.set_color(c, "Button", INK)
	t.set_color("font_disabled_color", "Button", Color("#9a8a70"))
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color("#5a4a3a")
	bg.set_corner_radius_all(2)
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color("#5ab04a")
	fill.set_corner_radius_all(2)
	t.set_stylebox("background", "ProgressBar", bg)
	t.set_stylebox("fill", "ProgressBar", fill)
	_theme = t
	return t


static func label(text: String, size: int = 10, color: Color = INK) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l


static func button(text: String) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_ALL
	return b


## Waits until the accept action is pressed (or a timeout, if > 0).
static func hp_color(frac: float) -> Color:
	if frac > 0.5:
		return Color("#5ab04a")
	if frac > 0.2:
		return Color("#e0b030")
	return Color("#d04a3a")
