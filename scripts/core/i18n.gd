extends Node
## Dil yönetimi. Metinler localization/<dil>.csv dosyalarındadır (Godot Localization sistemi).
## Yeni dil eklemek için: localization/ klasörüne yeni CSV koyup project.godot > Localization listesine
## eklemek ve aşağıdaki AVAILABLE listesine yazmak yeterli; oyun kodu değişmez.

signal locale_changed

## Projenin hedeflediği 14 dil (Aşama 10'da hepsi tamamlanacak)
const TARGET := ["tr", "en", "es", "pt_BR", "de", "fr", "it", "ja", "ko", "zh_CN", "ru", "ar", "hi", "nl"]
## Şu an çeviri dosyası tamamlanmış diller
const AVAILABLE := ["tr", "en"]
const NAMES := {"tr": "Türkçe", "en": "English", "es": "Español", "pt_BR": "Português (BR)", "de": "Deutsch",
	"fr": "Français", "it": "Italiano", "ja": "日本語", "ko": "한국어", "zh_CN": "简体中文", "ru": "Русский",
	"ar": "العربية", "hi": "हिन्दी", "nl": "Nederlands"}
const RTL := ["ar"]


func _ready() -> void:
	var saved: String = GameState.settings.get("locale", "")
	set_locale(saved if saved in AVAILABLE else detect_device_locale())


## Telefonun dilini bulur; desteklenmiyorsa İngilizce.
func detect_device_locale() -> String:
	var os_loc := OS.get_locale()          # ör. "tr_TR", "pt_BR", "en_US"
	if os_loc in AVAILABLE:
		return os_loc
	var lang := OS.get_locale_language()   # ör. "tr"
	for l in AVAILABLE:
		if l == lang or (l as String).begins_with(lang + "_"):
			return l
	return "en"


func set_locale(loc: String) -> void:
	TranslationServer.set_locale(loc)
	GameState.settings["locale"] = loc
	locale_changed.emit()


func current() -> String:
	return TranslationServer.get_locale()


func is_rtl() -> bool:
	return current() in RTL
