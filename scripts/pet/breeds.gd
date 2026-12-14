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
	"cat_angora": {"species": "cat", "key": "BREED_CAT_ANGORA", "main": Color(0.97, 0.97, 0.96), "light": Color(0.99, 0.99, 0.98),
		"dark": Color(0.95, 0.95, 0.94), "points": Color(0.95, 0.95, 0.94), "bar": Color(0.9, 0.9, 0.9),
		"pattern": 0, "light_amt": 0.6, "dark_amt": 0.0, "points_amt": 0.0, "iris": Color(0.95, 0.75, 0.2), "scale": 1.05, "name": "Prenses"},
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
	"dog_husky": {"species": "dog", "key": "BREED_DOG_HUSKY", "main": Color(0.42, 0.43, 0.45), "light": Color(0.95, 0.95, 0.94),
		"dark": Color(0.22, 0.22, 0.24), "points": Color(0.95, 0.95, 0.94), "bar": Color(0.2, 0.2, 0.2),
		"pattern": 0, "light_amt": 1.0, "dark_amt": 0.8, "points_amt": 1.0, "ears": "up", "iris": Color(0.45, 0.7, 0.95), "scale": 0.95, "name": "Kar"},
	"dog_labrador": {"species": "dog", "key": "BREED_DOG_LABRADOR", "main": Color(0.07, 0.065, 0.06), "light": Color(0.1, 0.09, 0.08),
		"dark": Color(0.05, 0.05, 0.05), "points": Color(0.05, 0.05, 0.05), "bar": Color(0.05, 0.05, 0.05),
		"pattern": 0, "light_amt": 0.3, "dark_amt": 0.3, "points_amt": 0.0, "ears": "down", "iris": Color(0.35, 0.2, 0.1), "scale": 0.97, "name": "Zeytin"},
	"dog_akbas": {"species": "dog", "key": "BREED_DOG_AKBAS", "main": Color(0.95, 0.93, 0.88), "light": Color(0.97, 0.96, 0.93),
		"dark": Color(0.92, 0.89, 0.82), "points": Color(0.9, 0.86, 0.78), "bar": Color(0.9, 0.86, 0.78),
		"pattern": 0, "light_amt": 0.5, "dark_amt": 0.3, "points_amt": 0.0, "ears": "down", "iris": Color(0.3, 0.18, 0.08), "scale": 1.15, "name": "Akbaş"},
	"dog_beagle": {"species": "dog", "key": "BREED_DOG_BEAGLE", "main": Color(0.72, 0.45, 0.2), "light": Color(0.97, 0.96, 0.93),
		"dark": Color(0.08, 0.07, 0.06), "points": Color(0.72, 0.45, 0.2), "bar": Color(0.08, 0.07, 0.06),
		"pattern": 0, "light_amt": 1.0, "dark_amt": 0.95, "points_amt": 0.0, "ears": "down", "iris": Color(0.3, 0.18, 0.08), "scale": 0.72, "name": "Fındık"},
	"dog_dalmatian": {"species": "dog", "key": "BREED_DOG_DALMATIAN", "main": Color(0.96, 0.95, 0.93), "light": Color(0.97, 0.96, 0.95),
		"dark": Color(0.96, 0.95, 0.93), "points": Color(0.96, 0.95, 0.93), "bar": Color(0.06, 0.06, 0.06),
		"pattern": 2, "light_amt": 0.2, "dark_amt": 0.0, "points_amt": 0.0, "ears": "down", "iris": Color(0.3, 0.18, 0.08), "scale": 0.98, "name": "Benek"},
	"dog_pomeranian": {"species": "dog", "key": "BREED_DOG_POMERANIAN", "main": Color(0.9, 0.58, 0.25), "light": Color(0.97, 0.8, 0.55),
		"dark": Color(0.85, 0.52, 0.2), "points": Color(0.85, 0.52, 0.2), "bar": Color(0.8, 0.5, 0.2),
		"pattern": 0, "light_amt": 0.7, "dark_amt": 0.2, "points_amt": 0.0, "ears": "up", "iris": Color(0.2, 0.12, 0.06), "scale": 0.5, "name": "Ponpon"},
	# ---------------- KUŞLAR
	"bird_budgie": {"species": "bird", "key": "BREED_BIRD_BUDGIE", "main": Color(0.33, 0.72, 0.22), "light": Color(0.96, 0.9, 0.3),
		"dark": Color(0.9, 0.85, 0.35), "points": Color(0.2, 0.25, 0.65), "bar": Color(0.05, 0.05, 0.05),
		"pattern": 3, "light_amt": 1.0, "dark_amt": 1.0, "points_amt": 1.0, "iris": Color(0.05, 0.05, 0.05), "scale": 1.25, "name": "Maviş"},
	"bird_canary": {"species": "bird", "key": "BREED_BIRD_CANARY", "main": Color(0.98, 0.83, 0.18), "light": Color(1.0, 0.88, 0.3),
		"dark": Color(0.92, 0.75, 0.15), "points": Color(0.98, 0.83, 0.18), "bar": Color(0.8, 0.62, 0.1),
		"pattern": 0, "light_amt": 1.0, "dark_amt": 1.0, "points_amt": 0.0, "iris": Color(0.05, 0.05, 0.05), "scale": 1.15, "name": "Limon"},
	"bird_cockatiel": {"species": "bird", "key": "BREED_BIRD_COCKATIEL", "crest": true, "crest_color": Color(0.96, 0.9, 0.55), "main": Color(0.55, 0.55, 0.56), "light": Color(0.96, 0.9, 0.55),
		"dark": Color(0.6, 0.6, 0.6), "points": Color(0.95, 0.5, 0.18), "bar": Color(0.95, 0.95, 0.95),
		"pattern": 0, "light_amt": 1.0, "dark_amt": 1.0, "points_amt": 1.0, "iris": Color(0.05, 0.05, 0.05), "scale": 1.6, "name": "Sultan"},
	"bird_budgie_blue": {"species": "bird", "key": "BREED_BIRD_BUDGIE_BLUE", "main": Color(0.3, 0.55, 0.92), "light": Color(0.97, 0.97, 0.97),
		"dark": Color(0.85, 0.88, 0.95), "points": Color(0.2, 0.25, 0.65), "bar": Color(0.05, 0.05, 0.05),
		"pattern": 3, "light_amt": 1.0, "dark_amt": 1.0, "points_amt": 1.0, "iris": Color(0.05, 0.05, 0.05), "scale": 1.25, "name": "Mavi"},
	"bird_lovebird": {"species": "bird", "key": "BREED_BIRD_LOVEBIRD", "main": Color(0.35, 0.75, 0.3), "light": Color(0.98, 0.45, 0.25),
		"dark": Color(0.25, 0.62, 0.25), "points": Color(0.95, 0.3, 0.2), "bar": Color(0.2, 0.45, 0.85),
		"pattern": 0, "light_amt": 1.0, "dark_amt": 1.0, "points_amt": 1.0, "iris": Color(0.05, 0.05, 0.05), "scale": 1.4, "name": "Cennet"},
	"bird_grey": {"species": "bird", "key": "BREED_BIRD_GREY", "main": Color(0.5, 0.51, 0.53), "light": Color(0.75, 0.76, 0.78),
		"dark": Color(0.4, 0.41, 0.43), "points": Color(0.85, 0.12, 0.1), "bar": Color(0.35, 0.36, 0.38),
		"pattern": 0, "light_amt": 0.8, "dark_amt": 1.0, "points_amt": 0.0, "tail_red": true, "iris": Color(0.95, 0.95, 0.85), "scale": 2.2, "name": "Jako"},
	"bird_cockatoo": {"species": "bird", "key": "BREED_BIRD_COCKATOO", "main": Color(0.97, 0.97, 0.95), "light": Color(0.98, 0.98, 0.96),
		"dark": Color(0.95, 0.95, 0.92), "points": Color(0.98, 0.9, 0.5), "bar": Color(0.95, 0.95, 0.92),
		"pattern": 0, "light_amt": 1.0, "dark_amt": 1.0, "points_amt": 0.4, "crest": true, "crest_color": Color(0.98, 0.85, 0.2), "iris": Color(0.05, 0.05, 0.05), "scale": 2.4, "name": "Kakadu"},
	"bird_macaw": {"species": "bird", "key": "BREED_BIRD_MACAW", "main": Color(0.88, 0.12, 0.1), "light": Color(0.92, 0.15, 0.12),
		"dark": Color(0.15, 0.4, 0.85), "points": Color(0.97, 0.97, 0.95), "bar": Color(0.98, 0.82, 0.15),
		"pattern": 0, "light_amt": 1.0, "dark_amt": 1.0, "points_amt": 1.0, "iris": Color(0.95, 0.9, 0.6), "scale": 2.8, "name": "Ara"}
}


static func get_breed(id: String) -> Dictionary:
	return LIST.get(id, LIST["cat_tabby"])


static func of_species(sp: String) -> Array:
	var out := []
	for k in LIST:
		if LIST[k].species == sp:
			out.append(k)
	return out
