extends RefCounted
## Cast colors, used for dialogue name tags and box borders.
## Matches the placeholder sprites in art/placeholder.

const COLORS := {
	"Jayden": Color("c3313b"),
	"Mike": Color("e8cf3a"),
	"Jason": Color("1f1f24"),
	"Aurora": Color("9fc3e6"),
	"Jesse": Color("8a4fc4"),
	"Sasha": Color("ef8fbf"),
	"Damien": Color("24345a"),
	"Cameron": Color("3f9a4a"),
	"Jackson": Color("8d8f95"),
	"Roy": Color("2fb5a8"),
	"Syd": Color("8a5a34"),
	"Mari": Color("f5b27a"),
	"Alexander": Color("6b6a2a"),
	"Kenya": Color("7a2434"),
	"Minerva": Color("d9c27a"),
}


static func color_of(speaker: String) -> Color:
	return COLORS.get(speaker, Color("5b6a70"))


## Dark text on light tags, light text on dark tags.
static func text_on(bg: Color) -> Color:
	return Color("15181b") if bg.get_luminance() > 0.55 else Color("f4f1ee")
