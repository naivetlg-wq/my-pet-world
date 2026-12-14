class_name Breeds
extends RefCounted
## Seçilebilir hayvanlar. Renkler gerçek ırk fotoğraflarındaki tipik tüy/tüy renklerinden alındı.
## main = ana renk, light = açık bölge (karın/göğüs; kuşta baş), dark = koyu bölge (sırt eyeri; kuşta kanat),
## points = uç bölge (yüz maskesi/kulak/kuyruk; kuşta yanak), bar = desen çizgisi rengi.
## pattern: 0 düz, 1 tekir çizgili, 2 benekli, 3 kuş kanadı dalgalı.

const SPECIES := ["cat", "dog", "bird"]

const LIST := {
	# ---------------- KEDİLER
	"cat_tabby": {"species": "cat", "key": "BREED_CAT_TABBY", "main": Color(0.56, 0.47, 0.36), "light": Color(0.86, 0.8, 0.7),
		"dark": Color(0.36, 0.28, 0.2), "points": Color(0.36, 0.28, 0.2), "bar": Color(0.16, 0.12, 0.09),
		"pattern": 1, "light_amt": 0.85, "dark_amt": 0.45, "points_amt": 0.0, "iris": Color(0.62, 0.68, 0.25), "scale": 1.0, "name": "Tekir"},
	"cat_ginger": {"species": "cat", "key": "BREED_CAT_GINGER", "main": Color(0.86, 0.52, 0.24), "light": Color(0.97, 0.88, 0.72),
		"dark": Color(0.72, 0.38, 0.14), "points": Color(0.72, 0.38, 0.14), "bar": Color(0.62, 0.3, 0.1),
		"pattern": 1, "light_amt": 0.9, "dark_amt": 0.4, "points_amt": 0.0, "iris": Color(0.85, 0.6, 0.18), "scale": 1.0, "name": "Sarman"},
	"cat_van": {"species": "cat", "key": "BREED_CAT_VAN", "main": Color(0.96, 0.95, 0.92), "light": Color(0.98, 0.97, 0.95),
		"dark": Color(0.96, 0.95, 0.92), "points": Color(0.74, 0.45, 0.24), "bar": Color(0.6, 0.34, 0.16),
		"pattern": 0, "light_amt": 1.0, "dark_amt": 0.0, "points_amt": 0.0, "tail_color": true, "iris": Color(0.35, 0.6, 0.9), "scale": 1.05, "name": "Pamuk"},
	"cat_black": {"species": "cat", "key": "BREED_CAT_BLACK", "main": Color(0.06, 0.055, 0.055), "light": Color(0.1, 0.09, 0.09),
		"dark": Color(0.04, 0.04, 0.04), "points": Color(0.04, 0.04, 0.04), "bar": Color(0.04, 0.04, 0.04),
		"pattern": 0, "light_amt": 0.3, "dark_amt": 0.3, "points_amt": 0.0, "iris": Color(0.9, 0.75, 0.15), "scale": 1.0, "name": "Boncuk"},
	"cat_grey": {"species": "cat", "key": "BREED_CAT_GREY", "main": Color(0.47, 0.5, 0.55), "light": Color(0.62, 0.65, 0.7),
		"dark": Color(0.4, 0.43, 0.48), "points": Color(0.4, 0.43, 0.48), "bar": Color(0.35, 0.38, 0.42),
		"pattern": 0, "light_amt": 0.4, "dark_amt": 0.2, "points_amt": 0.0, "iris": Color(0.9, 0.55, 0.15), "scale": 1.08, "name": "Duman"},
	# ---------------- KÖPEKLER
	"dog_shepherd": {"species": "dog", "key": "BREED_DOG_SHEPHERD", "main": Color(0.7, 0.46, 0.24), "light": Color(0.8, 0.6, 0.36),
		"dark": Color(0.07, 0.06, 0.05), "points": Color(0.08, 0.07, 0.06), "bar": Color(0.07, 0.06, 0.05),
		"pattern": 0, "light_amt": 0.6, "dark_amt": 1.0, "points_amt": 1.0, "ears": "up", "iris": Color(0.3, 0.18, 0.08), "scale": 1.0, "name": "Karabaş"},
	"dog_kangal": {"species": "dog", "key": "BREED_DOG_KANGAL", "main": Color(0.82, 0.7, 0.52), "light": Color(0.88, 0.8, 0.65),
		"dark": Color(0.78, 0.66, 0.48), "points": Color(0.1, 0.08, 0.07), "bar": Color(0.1, 0.08, 0.07),
		"pattern": 0, "light_amt": 0.5, "dark_amt": 0.2, "points_amt": 1.0, "ears": "down", "iris": Color(0.32, 0.2, 0.1), "scale": 1.18, "name": "Aslan"},
	"dog_golden": {"species": "dog", "key": "BREED_DOG_GOLDEN", "main": Color(0.84, 0.6, 0.3), "light": Color(0.93, 0.78, 0.52),
		"dark": Color(0.78, 0.54, 0.26), "points": Color(0.78, 0.54, 0.26), "bar": Color(0.7, 0.48, 0.22),
		"pattern": 0, "light_amt": 0.6, "dark_amt": 0.2, "points_amt": 0.0, "ears": "down", "iris": Color(0.32, 0.2, 0.1), "scale": 0.95, "name": "Pamuk"},
	# ---------------- KUŞLAR
	"bird_budgie": {"species": "bird", "key": "BREED_BIRD_BUDGIE", "main": Color(0.33, 0.72, 0.22), "light": Color(0.96, 0.9, 0.3),
		"dark": Color(0.9, 0.85, 0.35), "points": Color(0.2, 0.25, 0.65), "bar": Color(0.05, 0.05, 0.05),
		"pattern": 3, "light_amt": 1.0, "dark_amt": 1.0, "points_amt": 1.0, "iris": Color(0.05, 0.05, 0.05), "scale": 1.25, "name": "Maviş"},
	"bird_canary": {"species": "bird", "key": "BREED_BIRD_CANARY", "main": Color(0.98, 0.83, 0.18), "light": Color(1.0, 0.88, 0.3),
		"dark": Color(0.92, 0.75, 0.15), "points": Color(0.98, 0.83, 0.18), "bar": Color(0.8, 0.62, 0.1),
		"pattern": 0, "light_amt": 1.0, "dark_amt": 1.0, "points_amt": 0.0, "iris": Color(0.05, 0.05, 0.05), "scale": 1.15, "name": "Limon"},
	"bird_cockatiel": {"species": "bird", "key": "BREED_BIRD_COCKATIEL", "main": Color(0.55, 0.55, 0.56), "light": Color(0.96, 0.9, 0.55),
		"dark": Color(0.6, 0.6, 0.6), "points": Color(0.95, 0.5, 0.18), "bar": Color(0.95, 0.95, 0.95),
		"pattern": 0, "light_amt": 1.0, "dark_amt": 1.0, "points_amt": 1.0, "iris": Color(0.05, 0.05, 0.05), "scale": 1.6, "name": "Sultan"},
}


static func get_breed(id: String) -> Dictionary:
	return LIST.get(id, LIST["cat_tabby"])


static func of_species(sp: String) -> Array:
	var out := []
	for k in LIST:
		if LIST[k].species == sp:
			out.append(k)
	return out
