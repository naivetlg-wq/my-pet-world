class_name UiKit
extends RefCounted
## Ortak arayüz yardımcıları: tema, renkler, düğmeler. Tüm ekranlar aynı görünümü kullanır.

const BG := Color(0.99, 0.95, 0.89)
const INK := Color(0.27, 0.2, 0.17)
const ACCENT := Color(1.0, 0.55, 0.35)
const ACCENT2 := Color(0.42, 0.72, 0.95)
const GREEN := Color(0.45, 0.78, 0.45)
const MUTED := Color(0.62, 0.56, 0.52)

static var _theme: Theme


static func theme() -> Theme:
	if _theme:
		return _theme
	var t := Theme.new()
	t.default_font_size = 28
	t.set_color("font_color", "Label", INK)
	t.set_color("font_color", "Button", Color.WHITE)
	t.set_color("font_hover_color", "Button", Color.WHITE)
	t.set_color("font_pressed_color", "Button", Color.WHITE)
	t.set_color("font_focus_color", "Button", Color.WHITE)
	t.set_color("font_disabled_color", "Button", Color(1, 1, 1, 0.7))
	t.set_stylebox("normal", "Button", box(ACCENT, 26))
	t.set_stylebox("hover", "Button", box(ACCENT.lightened(0.08), 26))
	t.set_stylebox("pressed", "Button", box(ACCENT.darkened(0.12), 26))
	t.set_stylebox("disabled", "Button", box(MUTED.lightened(0.2), 26))
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	t.set_stylebox("panel", "PanelContainer", box(Color(1, 1, 1, 0.92), 28, 18))
	t.set_stylebox("normal", "LineEdit", box(Color.WHITE, 18, 14, Color(0.9, 0.82, 0.74)))
	t.set_stylebox("focus", "LineEdit", box(Color.WHITE, 18, 14, ACCENT))
	t.set_color("font_color", "LineEdit", INK)
	t.set_font_size("font_size", "LineEdit", 32)
	t.set_color("font_color", "CheckButton", INK)
	_theme = t
	return t


static func box(color: Color, radius := 20, margin := 14, border := Color(0, 0, 0, 0)) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.set_corner_radius_all(radius)
	s.content_margin_left = margin + 6
	s.content_margin_right = margin + 6
	s.content_margin_top = margin
	s.content_margin_bottom = margin
	if border.a > 0.0:
		s.set_border_width_all(3)
		s.border_color = border
	s.shadow_color = Color(0.4, 0.25, 0.1, 0.12)
	s.shadow_size = 6
	s.shadow_offset = Vector2(0, 3)
	return s


static func button(text: String, color := ACCENT, font_size := 30) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_size_override("font_size", font_size)
	b.add_theme_stylebox_override("normal", box(color, 26))
	b.add_theme_stylebox_override("hover", box(color.lightened(0.08), 26))
	b.add_theme_stylebox_override("pressed", box(color.darkened(0.12), 26))
	b.custom_minimum_size = Vector2(0, 84)
	b.pressed.connect(func() -> void: Sfx.play("pop", -10.0))
	return b


static func label(text: String, size := 28, color := INK, align := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.horizontal_alignment = align
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


static func icon(path: String, size := 40) -> TextureRect:
	var t := TextureRect.new()
	t.texture = load(path)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.custom_minimum_size = Vector2(size, size)
	return t


static func margin(child: Control, l := 24, t := 24, r := 24, b := 24) -> MarginContainer:
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", l)
	m.add_theme_constant_override("margin_top", t)
	m.add_theme_constant_override("margin_right", r)
	m.add_theme_constant_override("margin_bottom", b)
	m.add_child(child)
	return m


## Çentikli telefonlarda üst/alt güvenli alan payı (piksel, arayüz ölçeğinde)
static func safe_insets(ctrl: Control) -> Vector4:
	var safe := DisplayServer.get_display_safe_area()
	var screen := DisplayServer.screen_get_size()
	if screen.x <= 0 or safe.size.x <= 0:
		return Vector4(0, 0, 0, 0)
	var vp := ctrl.get_viewport_rect().size
	var sc := vp.y / float(screen.y)
	return Vector4(safe.position.x * sc, safe.position.y * sc,
		(screen.x - safe.end.x) * sc, (screen.y - safe.end.y) * sc)


## Ekranın ortasında yuvarlak köşeli bilgi kutusu (dokununca kapanır)
static func popup(parent: Control, title: String, text: String, button_text := "") -> Control:
	var shade := ColorRect.new()
	shade.color = Color(0.2, 0.12, 0.08, 0.45)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", box(Color(1, 0.98, 0.95), 32, 30))
	panel.set_anchors_preset(Control.PRESET_CENTER)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 18)
	v.custom_minimum_size = Vector2(560, 0)
	v.add_child(label(title, 34, ACCENT, HORIZONTAL_ALIGNMENT_CENTER))
	v.add_child(label(text, 25, INK))
	var ok := button(button_text if button_text != "" else parent.tr("OK"), ACCENT, 28)
	ok.pressed.connect(shade.queue_free)
	v.add_child(ok)
	panel.add_child(v)
	shade.add_child(panel)
	parent.add_child(shade)
	panel.reset_size()
	panel.position = (parent.get_viewport_rect().size - panel.size) * 0.5
	panel.resized.connect(func() -> void: panel.position = (parent.get_viewport_rect().size - panel.size) * 0.5)
	return shade
