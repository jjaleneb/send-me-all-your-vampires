extends RefCounted
## Chapter 1 locations, built as lit 3D sets behind the 2D actors.
## Each function gets a SetKit (scenes/shared/set_kit.gd). Meters; the actors
## stand on z = 0 and the screen's x in pixels / 36 is the x in meters.
## Mark anything a scene needs to move with k.marks["name"] = node.

const Kit := preload("res://scenes/shared/set_kit.gd")
const R := "res://art/environment/ranch/"

var marks := {}


# ------------------------------------------------------------------ helpers

## Room as wide as the view, corners just showing at the back.
func _room(k: Kit, depth: float, h: float, wall: Material, floor_m: Material, ceil_m: Material) -> void:
	k.room(-1.6, k.w() + 1.6, depth, h, wall, floor_m, ceil_m)


## Rotated slab, for roofs.
func _slab(k: Kit, center: Vector3, size: Vector3, rot_deg: Vector3, m: Material, parent: Node3D = null) -> MeshInstance3D:
	var mi: MeshInstance3D = k.box(Vector3.ZERO, size, m, true, parent)
	mi.position = center
	mi.rotation_degrees = rot_deg
	return mi


## Gable roof running along x, over a building from z0 to z1.
func _gable(k: Kit, x0: float, x1: float, z0: float, z1: float, wall_h: float, pitch: float, m: Material) -> void:
	var half := (z1 - z0) * 0.5
	var run := half / cos(deg_to_rad(pitch)) + 0.4
	var rise := tan(deg_to_rad(pitch)) * half
	var cz := (z0 + z1) * 0.5
	var y := wall_h + rise * 0.5
	_slab(k, Vector3((x0 + x1) * 0.5, y, cz - half * 0.5), Vector3(x1 - x0 + 0.6, 0.12, run), Vector3(-pitch, 0, 0), m)
	_slab(k, Vector3((x0 + x1) * 0.5, y, cz + half * 0.5), Vector3(x1 - x0 + 0.6, 0.12, run), Vector3(pitch, 0, 0), m)


## Gable-end triangle filled with stacked boxes (stepped, reads as pixel art).
func _gable_end(k: Kit, x: float, z0: float, z1: float, wall_h: float, pitch: float, m: Material, thick := 0.15) -> void:
	var half := (z1 - z0) * 0.5
	var rise := tan(deg_to_rad(pitch)) * half
	var steps := 8
	for i in steps:
		var t := float(i) / steps
		var hw := half * (1.0 - t)
		var cz := (z0 + z1) * 0.5
		k.blk(Vector3(x - thick * 0.5, wall_h + rise * t, cz - hw), Vector3(x + thick * 0.5, wall_h + rise * (t + 1.0 / steps), cz + hw), m)


# ------------------------------------------------------------------ Jason's house

func jason_house(k: Kit) -> void:
	k.tint = Color(0.96, 0.88, 0.8)
	k.env({"ambient": Color(0.5, 0.45, 0.4), "ambient_energy": 0.32, "haze": 0.018,
		"haze_color": Color(0.9, 0.82, 0.7), "fog": Color(0.2, 0.17, 0.14)})
	var depth := 3.2
	var h := 2.75
	var z := -depth
	var wood := k.mat("planks", Color(0.42, 0.28, 0.17), Color(0.3, 0.19, 0.1), 0.5)
	var dark := k.mat("vplanks", Color(0.28, 0.18, 0.11), Color(0.2, 0.12, 0.08), 0.6)
	var trim := k.flat(Color(0.86, 0.82, 0.72), 0.6)
	_room(k, depth, h, k.mat("damask", Color(0.43, 0.48, 0.38), Color(0.36, 0.41, 0.32)),
		wood, k.mat("noise", Color(0.8, 0.77, 0.68), Color(0.7, 0.67, 0.6)))
	k.vignette = 0.55
	k.wainscot(-1.6, k.w() + 1.6, z, 0.9, dark, trim)
	k.blk(Vector3(-1.6, h - 0.12, z), Vector3(k.w() + 1.6, h, z + 0.06), trim)  # crown

	# front door with a little window, coat rack
	k.blk(Vector3(-0.15, 0, z), Vector3(1.35, 2.25, z + 0.06), trim)
	k.blk(Vector3(0.0, 0, z + 0.06), Vector3(1.2, 2.15, z + 0.12), dark)
	k.blk(Vector3(0.35, 1.5, z + 0.12), Vector3(0.85, 1.9, z + 0.13), k.glow(Color(0.6, 0.66, 0.7), 0.7))
	k.box(Vector3(1.0, 1.05, z + 0.17), Vector3(0.06, 0.06, 0.06), k.flat(Color(0.75, 0.62, 0.3), 0.3, 0.9))
	k.cyl(Vector3(1.75, 0, z + 0.3), 0.03, 1.8, dark)
	k.blk(Vector3(1.6, 1.45, z + 0.15), Vector3(1.95, 1.75, z + 0.45), k.mat("noise", Color(0.25, 0.22, 0.2), Color(0.15, 0.13, 0.12)))

	# rainy window with a radiator under it, grey daylight coming in
	k.window(2.4, 4.0, 1.05, 2.15, z + 0.02, Color(0.56, 0.63, 0.68), trim, true, 0.9)
	k.spot(Vector3(3.2, 1.7, z - 0.4), Vector3(4.2, 0, -0.5), Color(0.72, 0.8, 0.88), 2.2, 8.0, 32.0, true, 0.8)
	for i in 8:
		k.blk(Vector3(2.55 + i * 0.17, 0.12, z + 0.08), Vector3(2.65 + i * 0.17, 0.7, z + 0.25), k.flat(Color(0.7, 0.7, 0.68), 0.5, 0.5))

	# couch, rug and coffee table
	var fabric := k.mat("carpet", Color(0.42, 0.22, 0.15), Color(0.32, 0.16, 0.1))
	k.blk(Vector3(4.8, 0.1, z + 0.1), Vector3(7.5, 0.48, z + 1.05), fabric)
	k.blk(Vector3(4.8, 0.48, z + 0.1), Vector3(7.5, 1.0, z + 0.38), fabric)
	k.blk(Vector3(4.65, 0.1, z + 0.1), Vector3(4.95, 0.7, z + 1.05), fabric)
	k.blk(Vector3(7.35, 0.1, z + 0.1), Vector3(7.65, 0.7, z + 1.05), fabric)
	k.blk(Vector3(5.0, 0.48, z + 0.38), Vector3(5.6, 0.78, z + 0.55), k.flat(Color(0.7, 0.62, 0.45)))
	k.blk(Vector3(4.4, 0, -2.0), Vector3(8.0, 0.015, -0.2), k.mat("carpet", Color(0.45, 0.14, 0.12), Color(0.75, 0.6, 0.35)), false)
	k.table(5.3, 7.0, -1.6, -1.05, 0.42, wood, dark)
	k.cyl(Vector3(5.7, 0.42, -1.35), 0.05, 0.1, k.flat(Color(0.85, 0.83, 0.78), 0.3))
	k.blk(Vector3(6.2, 0.42, -1.5), Vector3(6.7, 0.44, -1.15), k.flat(Color(0.8, 0.78, 0.7)))
	for i in 3:
		k.frame(5.3 + i * 0.75, 1.75, z + 0.03, 0.5 if i != 1 else 0.6, 0.62, Color(0.2, 0.13, 0.08),
			Color(0.5, 0.45, 0.35).darkened(i * 0.1), Color(0.25, 0.3, 0.32))

	# floor lamp, the main warm light
	k.cyl(Vector3(8.15, 0, z + 0.45), 0.15, 0.04, dark)
	k.cyl(Vector3(8.15, 0, z + 0.45), 0.02, 1.55, k.flat(Color(0.6, 0.5, 0.3), 0.3, 0.8))
	k.box(Vector3(8.15, 1.62, z + 0.45), Vector3(0.42, 0.3, 0.42), k.glow(Color(1.0, 0.78, 0.5), 0.9))
	k.omni(Vector3(8.15, 1.45, z + 0.8), Color(1.0, 0.72, 0.45), 1.8, 6.5, true)

	# bookshelf
	k.shelf(9.2, 10.7, z + 0.05, z + 0.4, 2.0, 5, dark,
		[Color(0.5, 0.15, 0.12), Color(0.2, 0.28, 0.35), Color(0.6, 0.55, 0.4), Color(0.2, 0.3, 0.2), Color(0.35, 0.3, 0.25)], 0.32)

	# doorway to a lit kitchen
	k.blk(Vector3(11.4, 0, z), Vector3(12.8, 2.2, z + 0.06), trim)
	k.blk(Vector3(11.55, 0, z + 0.06), Vector3(12.65, 2.1, z + 0.07), k.glow(Color(0.95, 0.75, 0.48), 0.45))
	k.omni(Vector3(12.1, 1.6, z + 0.6), Color(1.0, 0.75, 0.45), 1.0, 4.0)

	# old TV on a stand
	k.blk(Vector3(13.0, 0, z + 0.1), Vector3(14.6, 0.55, z + 0.6), dark)
	k.blk(Vector3(13.25, 0.55, z + 0.12), Vector3(14.35, 1.3, z + 0.65), k.flat(Color(0.12, 0.12, 0.13), 0.5))
	k.blk(Vector3(13.35, 0.65, z + 0.65), Vector3(14.1, 1.2, z + 0.66), k.glow(Color(0.35, 0.45, 0.55), 0.5))

	k.pendant(Vector3(6.2, 2.3, -1.4), h, Color(1.0, 0.8, 0.55), 1.0, 5.0)


# ------------------------------------------------------------------ The Tavern (garage)

func tavern(k: Kit) -> void:
	k.tint = Color(0.88, 0.93, 0.98)
	k.env({"ambient": Color(0.5, 0.55, 0.6), "ambient_energy": 0.35, "haze": 0.025,
		"haze_color": Color(0.8, 0.85, 0.88), "bg": Color(0.55, 0.6, 0.63), "fog": Color(0.45, 0.5, 0.53), "fog_density": 0.015})
	var depth := 4.5
	var h := 4.2
	var z := -depth
	var block := k.mat("block", Color(0.56, 0.57, 0.53), Color(0.43, 0.43, 0.41))
	var concrete := k.mat("noise", Color(0.43, 0.43, 0.41), Color(0.3, 0.3, 0.29), 0.55)
	var steel := k.mat("metal", Color(0.32, 0.33, 0.34), Color(0.2, 0.2, 0.21), 0.5, 0.6)
	k.vignette = 0.6
	var x0 := -1.6
	var x1 := k.w() + 1.6
	# floor, ceiling, side walls
	k.blk(Vector3(x0 - 0.3, -0.3, z - 12), Vector3(x1 + 0.3, 0, 12), concrete)
	k.blk(Vector3(x0 - 0.3, h, z - 0.3), Vector3(x1 + 0.3, h + 0.3, 12), steel, false)
	k.blk(Vector3(x0 - 0.3, 0, z), Vector3(x0, h, 12), block)
	k.blk(Vector3(x1, 0, z), Vector3(x1 + 0.3, h, 12), block)
	# back wall with the roll-up door opening (x -0.6 .. 3.4)
	var dx0 := -0.6
	var dx1 := 3.4
	var dh := 3.2
	k.blk(Vector3(x0, 0, z - 0.3), Vector3(dx0, h, z), block)
	k.blk(Vector3(dx1, 0, z - 0.3), Vector3(x1, h, z), block)
	k.blk(Vector3(dx0, dh, z - 0.3), Vector3(dx1, h, z), block)
	k.blk(Vector3(dx0, 2.6, z - 0.25), Vector3(dx1, dh, z - 0.05), k.mat("siding", Color(0.6, 0.6, 0.58), Color(0.38, 0.38, 0.37), 0.5, 0.5))
	k.blk(Vector3(dx0 - 0.12, 0, z), Vector3(dx0, dh, z + 0.08), k.flat(Color(0.75, 0.6, 0.15)))
	k.blk(Vector3(dx1, 0, z), Vector3(dx1 + 0.12, dh, z + 0.08), k.flat(Color(0.75, 0.6, 0.15)))
	# outside: wet lot, a building across the street, firs, rain
	k.blk(Vector3(dx0 - 4, 0, z - 14), Vector3(dx1 + 4, 0.01, z - 0.3), k.flat(Color(0.2, 0.21, 0.22), 0.12, 0.2), false)
	k.blk(Vector3(-4.0, 0, z - 14), Vector3(6.0, 3.8, z - 10), k.mat("siding", Color(0.5, 0.48, 0.44), Color(0.32, 0.3, 0.28)))
	k.window(0.0, 1.2, 1.2, 2.2, z - 9.98, Color(0.85, 0.7, 0.45), k.flat(Color(0.8, 0.8, 0.78)), false, 0.6)
	for i in 6:
		k.tree(-6.0 + i * 2.6, z - 18 - k.rng.randf() * 4, 1.3)
	k.rain3d(Vector3(1.4, 0, z - 4), Vector3(3.5, 2.2, 4), 500)
	k.spot(Vector3(1.4, 3.0, z - 2.5), Vector3(2.5, 0, -1.0), Color(0.75, 0.82, 0.88), 3.0, 10.0, 40.0, true, 1.2)
	# trusses
	for i in 6:
		var tx := -1.0 + i * 3.0
		k.blk(Vector3(tx, h - 0.35, z), Vector3(tx + 0.15, h - 0.2, 12), steel, false)

	# the car she's working on, up on stands with a wheel off
	k.car(Vector3(7.5, 0.18, -1.7), Color(0.22, 0.3, 0.42), 4.4)
	k.blk(Vector3(5.6, 0, -2.4), Vector3(5.9, 0.4, -2.2), k.flat(Color(0.7, 0.15, 0.1), 0.4, 0.5))
	k.cyl(Vector3(4.55, 0, -0.8), 0.33, 0.22, k.flat(Color(0.06, 0.06, 0.07), 0.7))
	k.blk(Vector3(4.4, 0.22, -0.95), Vector3(4.7, 0.24, -0.65), k.flat(Color(0.6, 0.6, 0.62), 0.3, 0.9))
	# tire stack
	for i in 4:
		k.cyl(Vector3(-0.2 + 0.0, i * 0.24, z + 0.6), 0.34, 0.23, k.flat(Color(0.07, 0.07, 0.08), 0.75), 10)
	for i in 3:
		k.cyl(Vector3(4.2, i * 0.24, z + 0.5), 0.34, 0.23, k.flat(Color(0.07, 0.07, 0.08), 0.75), 10)

	# red tool chest, workbench, pegboard
	var red := k.mat("metal", Color(0.62, 0.1, 0.08), Color(0.3, 0.05, 0.04), 0.35, 0.4)
	k.blk(Vector3(10.9, 0.1, z + 0.05), Vector3(12.3, 1.25, z + 0.7), red)
	for i in 5:
		k.blk(Vector3(11.0, 0.25 + i * 0.2, z + 0.7), Vector3(12.2, 0.27 + i * 0.2, z + 0.72), k.flat(Color(0.75, 0.75, 0.75), 0.3, 0.9), false)
	var wood := k.mat("planks", Color(0.5, 0.36, 0.22), Color(0.35, 0.24, 0.14), 0.7)
	k.table(12.6, 15.6, z + 0.05, z + 0.8, 0.95, wood, steel)
	k.blk(Vector3(12.6, 1.15, z + 0.01), Vector3(15.6, 2.4, z + 0.04), k.mat("carpet", Color(0.62, 0.48, 0.3), Color(0.25, 0.18, 0.1), 0.9, 0.0, 16))
	k.goods(12.8, 15.4, 1.4, z + 0.04, z + 0.1, [Color(0.6, 0.6, 0.62), Color(0.15, 0.15, 0.16), Color(0.7, 0.12, 0.1)], 0.5, true)
	k.goods(12.7, 15.4, 0.95, z + 0.2, z + 0.6, [Color(0.2, 0.4, 0.6), Color(0.7, 0.55, 0.1), Color(0.3, 0.3, 0.3)], 0.3)
	k.shelf(8.0, 10.4, z + 0.05, z + 0.5, 2.0, 4, steel, [Color(0.15, 0.3, 0.6), Color(0.85, 0.6, 0.1), Color(0.6, 0.12, 0.1), Color(0.2, 0.5, 0.25)], 0.3)

	k.words("THE TAVERN", Vector3(8.6, 3.05, z + 0.02), Color(0.92, 0.9, 0.84), 48)
	k.poster(6.0, 1.9, z + 0.01, 0.6, 0.85, Color(0.85, 0.82, 0.72), Color(0.6, 0.2, 0.15))
	for i in 4:
		k.blk(Vector3(-1.0 + i * 3.6, 0, -3.2 + k.rng.randf()), Vector3(0.2 + i * 3.6, 0.004, -2.6 + k.rng.randf()), k.flat(Color(0.12, 0.12, 0.12), 0.2), false)
	k.tubes(4.0, 10.0, h - 0.5, -1.2)
	k.tubes(6.0, 13.0, h - 0.5, -3.4)


# ------------------------------------------------------------------ Mari's soccer game

func soccer(k: Kit) -> void:
	k.tint = Color(0.96, 0.98, 1.0)
	k.env({"bg": Color(0.63, 0.68, 0.71), "ambient": Color(0.6, 0.65, 0.68), "ambient_energy": 0.55,
		"fog": Color(0.62, 0.67, 0.7), "fog_density": 0.012, "haze": 0.004})
	k.sun(Vector3(-50, -30, 0), Color(0.85, 0.9, 0.95), 0.9)
	var grass := k.mat("noise", Color(0.28, 0.4, 0.2), Color(0.2, 0.3, 0.15), 0.85)
	k.blk(Vector3(-60, -0.3, -140), Vector3(80, 0, 14), grass)
	var line := k.flat(Color(0.88, 0.9, 0.86), 0.8)
	k.blk(Vector3(-40, 0, -1.1), Vector3(60, 0.012, -0.98), line, false)   # touchline
	k.blk(Vector3(14.0, 0, -22), Vector3(14.12, 0.012, -1.1), line, false)  # goal line
	k.blk(Vector3(14.0, 0, -15.5), Vector3(-2.5, 0.012, -15.38), line, false)
	k.blk(Vector3(-2.5, 0, -15.5), Vector3(-2.38, 0.012, -5.0), line, false)
	# goal, side on
	var white := k.flat(Color(0.92, 0.92, 0.9), 0.4)
	for gz in [-7.5, -14.8]:
		k.blk(Vector3(14.0, 0, gz - 0.06), Vector3(14.12, 2.44, gz + 0.06), white)
	k.blk(Vector3(14.0, 2.38, -14.86), Vector3(14.12, 2.5, -7.44), white)
	k.blk(Vector3(15.6, 0, -14.8), Vector3(15.62, 2.0, -7.5), k.flat(Color(0.7, 0.72, 0.7, 1), 0.9), false)
	# bench with a little shelter
	var alu := k.flat(Color(0.7, 0.72, 0.74), 0.35, 0.7)
	k.blk(Vector3(0.6, 0.45, -3.4), Vector3(4.6, 0.5, -3.0), alu)
	for bx in [0.7, 2.5, 4.4]:
		k.blk(Vector3(bx, 0, -3.3), Vector3(bx + 0.06, 0.45, -3.1), alu)
	k.blk(Vector3(0.4, 0, -4.0), Vector3(4.8, 2.1, -3.9), k.flat(Color(0.12, 0.25, 0.16), 0.5))
	k.blk(Vector3(0.3, 2.1, -4.1), Vector3(4.9, 2.18, -2.6), k.flat(Color(0.12, 0.25, 0.16), 0.5))
	for gx in [0.4, 4.7]:
		k.blk(Vector3(gx, 0, -2.75), Vector3(gx + 0.07, 2.1, -2.68), alu)
	k.goods(1.0, 3.6, 0.5, -3.35, -3.1, [Color(0.2, 0.4, 0.8), Color(0.9, 0.9, 0.9), Color(0.1, 0.1, 0.1)], 0.25)
	k.cyl(Vector3(5.4, 0, -2.4), 0.22, 0.5, k.flat(Color(0.85, 0.5, 0.1), 0.4))
	# bleachers across the field, with a crowd
	for i in 8:
		var by := i * 0.42
		var bz := -30.0 - i * 0.7
		k.blk(Vector3(-12, by, bz - 0.7), Vector3(26, by + 0.42, bz), alu)
		k.goods(-11.5, 25.5, by + 0.42, bz - 0.5, bz - 0.2, [Color(0.15, 0.4, 0.2), Color(0.95, 0.85, 0.2), Color(0.3, 0.3, 0.32), Color(0.7, 0.68, 0.65)], 0.9)
	k.blk(Vector3(-12, 3.4, -36.5), Vector3(26, 6.0, -36.2), k.flat(Color(0.15, 0.4, 0.2), 0.6))
	k.words("GO DUCKS", Vector3(7, 4.6, -36.1), Color(0.95, 0.85, 0.2), 96)
	# light towers and the tree line
	for lx in [-14.0, 30.0]:
		k.blk(Vector3(lx, 0, -33), Vector3(lx + 0.4, 15, -32.6), k.flat(Color(0.5, 0.52, 0.54), 0.5, 0.6))
		k.blk(Vector3(lx - 1.2, 15, -33.1), Vector3(lx + 1.6, 16.4, -32.6), k.glow(Color(0.9, 0.92, 0.95), 0.6))
	for i in 40:
		k.tree(-40 + i * 2.4 + k.rng.randf() * 1.5, -48 - k.rng.randf() * 10, 2.2 + k.rng.randf() * 0.8)
	k.sprite(R + "hills.png", Vector3(10, -6, -190), 4.5, false)


# ------------------------------------------------------------------ AV room

func av_room(k: Kit) -> void:
	k.tint = Color(0.92, 0.96, 1.0)
	k.env({"ambient": Color(0.5, 0.55, 0.6), "ambient_energy": 0.3, "haze": 0.012, "fog": Color(0.2, 0.22, 0.25)})
	var depth := 3.4
	var h := 3.0
	var z := -depth
	var black := k.flat(Color(0.07, 0.07, 0.08), 0.5)
	_room(k, depth, h, k.mat("block", Color(0.66, 0.66, 0.6), Color(0.55, 0.55, 0.5)),
		k.mat("carpet", Color(0.3, 0.33, 0.38), Color(0.22, 0.25, 0.3)),
		k.mat("ceiling", Color(0.5, 0.5, 0.48), Color(0.36, 0.36, 0.35)))
	k.baseboard(-1.6, k.w() + 1.6, z, k.flat(Color(0.2, 0.2, 0.22)))

	# gear shelves on the left
	k.shelf(-1.2, 1.6, z + 0.05, z + 0.55, 2.1, 5, k.flat(Color(0.35, 0.36, 0.38), 0.5, 0.5),
		[Color(0.1, 0.1, 0.11), Color(0.2, 0.2, 0.22), Color(0.55, 0.55, 0.5), Color(0.3, 0.25, 0.2)], 0.36)
	for i in 3:
		k.cyl(Vector3(-0.6 + i * 0.6, 0, z + 0.9), 0.25, 0.1, k.flat(Color(0.12, 0.12, 0.13), 0.7), 10)

	# the long table with the podcast setup (Jayden ends up under it)
	var lam := k.flat(Color(0.62, 0.6, 0.55), 0.6)
	var leg := k.flat(Color(0.25, 0.25, 0.27), 0.4, 0.7)
	k.table(2.1, 6.3, -1.4, -0.45, 0.76, lam, leg)
	k.blk(Vector3(2.6, 0.76, -1.2), Vector3(3.6, 0.86, -0.75), black)  # mixer
	for i in 8:
		k.box(Vector3(2.7 + i * 0.11, 0.87, -0.8), Vector3(0.03, 0.02, 0.03), k.glow([Color(0.2, 1, 0.3), Color(1, 0.7, 0.1), Color(1, 0.2, 0.1)][i % 3], 3.0), false)
	k.blk(Vector3(4.1, 0.76, -1.3), Vector3(4.9, 0.78, -0.8), black)  # laptop
	k.blk(Vector3(4.1, 0.78, -1.32), Vector3(4.9, 1.28, -1.28), black)
	k.blk(Vector3(4.15, 0.83, -1.28), Vector3(4.85, 1.23, -1.27), k.glow(Color(0.45, 0.6, 0.85), 1.2))
	for mx in [3.0, 5.6]:
		k.blk(Vector3(mx, 0.76, -1.0), Vector3(mx + 0.03, 1.15, -0.97), leg)
		k.box(Vector3(mx + 0.015, 1.2, -0.98), Vector3(0.09, 0.14, 0.09), black)
	for i in 6:  # cables hanging off the edge
		k.blk(Vector3(2.4 + i * 0.55, 0.1, -0.5), Vector3(2.42 + i * 0.55, 0.76, -0.48), black, false)

	# podcast corner: foam panels and an ON AIR light
	for i in 4:
		for j in 2:
			k.blk(Vector3(2.4 + i * 0.6, 1.3 + j * 0.6, z), Vector3(2.95 + i * 0.6, 1.85 + j * 0.6, z + 0.06),
				k.mat("tile", Color(0.18, 0.18, 0.2), Color(0.13, 0.13, 0.15), 1.0, 0.0, 16))
	k.blk(Vector3(5.0, 2.4, z), Vector3(5.9, 2.7, z + 0.08), black)
	k.words("ON AIR", Vector3(5.45, 2.55, z + 0.09), Color(1.0, 0.25, 0.2), 9, 3.0, 0.6)

	# equipment rack with blinking lights
	k.blk(Vector3(7.0, 0, z + 0.05), Vector3(8.2, 2.0, z + 0.7), black)
	for i in 10:
		k.blk(Vector3(7.1, 0.2 + i * 0.17, z + 0.7), Vector3(8.1, 0.33 + i * 0.17, z + 0.72), k.flat(Color(0.16, 0.16, 0.17), 0.4, 0.6))
		k.box(Vector3(7.2 + (i % 3) * 0.08, 0.27 + i * 0.17, z + 0.73), Vector3(0.025, 0.025, 0.01), k.glow(Color(0.3, 1, 0.4) if i % 4 else Color(1, 0.6, 0.1), 3.0), false)

	# whiteboard, high window, posters, the door Aurora comes through
	k.blk(Vector3(8.7, 1.0, z), Vector3(10.9, 1.95, z + 0.04), k.flat(Color(0.88, 0.9, 0.9), 0.15))
	k.blk(Vector3(8.65, 0.95, z), Vector3(10.95, 1.0, z + 0.1), k.flat(Color(0.6, 0.6, 0.62), 0.3, 0.8))
	k.window(8.9, 10.7, 2.2, 2.65, z + 0.02, Color(0.55, 0.6, 0.65), k.flat(Color(0.5, 0.5, 0.5)), true, 0.7)
	k.poster(0.4, 2.45, z + 0.01, 0.7, 0.5, Color(0.2, 0.15, 0.3), Color(0.9, 0.4, 0.3))
	k.poster(13.9, 1.6, z + 0.01, 0.6, 0.85, Color(0.85, 0.8, 0.6), Color(0.1, 0.1, 0.12))
	k.blk(Vector3(11.3, 0, z), Vector3(12.5, 2.2, z + 0.05), k.flat(Color(0.3, 0.3, 0.32), 0.5, 0.5))
	k.blk(Vector3(11.4, 0, z + 0.05), Vector3(12.4, 2.12, z + 0.1), k.mat("vplanks", Color(0.5, 0.38, 0.24), Color(0.38, 0.28, 0.18), 0.6))
	k.blk(Vector3(11.65, 1.3, z + 0.1), Vector3(11.85, 1.9, z + 0.11), k.glow(Color(0.9, 0.92, 0.85), 1.0))
	k.box(Vector3(12.25, 1.05, z + 0.14), Vector3(0.12, 0.04, 0.06), k.flat(Color(0.7, 0.7, 0.7), 0.3, 0.9))

	k.tubes(1.0, 5.5, h - 0.08, -1.3)
	k.tubes(7.5, 12.5, h - 0.08, -1.3)
	k.tubes(3.0, 8.0, h - 0.08, -2.8, Color(0.85, 0.95, 1.0), 0.5)


# ------------------------------------------------------------------ the party (flashback)

func party(k: Kit) -> void:
	k.tint = Color(0.86, 0.78, 0.84)
	k.env({"ambient": Color(0.32, 0.27, 0.38), "ambient_energy": 0.3, "haze": 0.035,
		"haze_color": Color(0.85, 0.8, 0.9), "fog": Color(0.1, 0.07, 0.1), "glow": 0.9})
	var depth := 3.4
	var h := 2.7
	var z := -depth
	var wood := k.mat("planks", Color(0.35, 0.23, 0.14), Color(0.25, 0.16, 0.09), 0.45)
	var trim := k.flat(Color(0.75, 0.7, 0.62), 0.6)
	_room(k, depth, h, k.mat("stripes", Color(0.42, 0.33, 0.38), Color(0.36, 0.28, 0.32)), wood,
		k.mat("noise", Color(0.6, 0.58, 0.55), Color(0.5, 0.48, 0.45)))
	k.vignette = 0.55
	k.baseboard(-1.6, k.w() + 1.6, z, trim)

	# string lights along the top of the wall
	var cols := [Color(1, 0.3, 0.4), Color(0.3, 0.7, 1), Color(1, 0.8, 0.3), Color(0.5, 1, 0.5)]
	var x := -1.4
	var i := 0
	while x < k.w() + 1.4:
		var y := h - 0.25 - absf(sin(x * 1.1)) * 0.2
		k.box(Vector3(x, y, z + 0.08), Vector3(0.05, 0.07, 0.05), k.glow(cols[i % 4], 5.0), false)
		if i % 5 == 0:
			k.omni(Vector3(x, y - 0.1, z + 0.5), cols[i % 4], 0.5, 2.5)
		x += 0.35
		i += 1

	# couch with coats piled on it
	var fabric := k.mat("carpet", Color(0.2, 0.25, 0.3), Color(0.14, 0.18, 0.22))
	k.blk(Vector3(-0.8, 0.1, z + 0.1), Vector3(2.2, 0.48, z + 1.0), fabric)
	k.blk(Vector3(-0.8, 0.48, z + 0.1), Vector3(2.2, 1.0, z + 0.35), fabric)
	k.blk(Vector3(0.2, 0.48, z + 0.4), Vector3(1.2, 0.62, z + 0.95), k.flat(Color(0.12, 0.1, 0.1)))
	# speakers
	for sx in [2.8, 9.4]:
		k.blk(Vector3(sx, 0, z + 0.1), Vector3(sx + 0.6, 1.1, z + 0.6), k.flat(Color(0.06, 0.06, 0.07), 0.6))
		k.cyl(Vector3(sx + 0.3, 0.3, z + 0.6), 0.2, 0.02, k.flat(Color(0.15, 0.15, 0.16), 0.4))
		k.box(Vector3(sx + 0.3, 0.95, z + 0.61), Vector3(0.03, 0.03, 0.01), k.glow(Color(0.3, 0.6, 1), 4.0), false)
	# table of red cups and bottles
	k.table(4.4, 6.4, -2.4, -1.6, 0.75, wood, wood)
	for j in 14:
		k.cyl(Vector3(4.55 + k.rng.randf() * 1.7, 0.75, -2.3 + k.rng.randf() * 0.6), 0.04, 0.11, k.flat(Color(0.8, 0.1, 0.1), 0.4))
	k.bottles(4.6, 5.4, 0.75, -2.1, [Color(0.25, 0.4, 0.15), Color(0.5, 0.3, 0.1), Color(0.8, 0.8, 0.75)])
	for j in 6:
		k.cyl(Vector3(1.0 + k.rng.randf() * 10, 0, -0.6 - k.rng.randf() * 1.5), 0.04, 0.11, k.flat(Color(0.8, 0.1, 0.1), 0.4))
	# window to the dark yard, a red lamp and a blue lamp
	k.window(6.9, 8.6, 1.0, 2.1, z + 0.02, Color(0.07, 0.09, 0.15), trim, true, 0.6)
	k.cyl(Vector3(2.4, 0, z + 0.3), 0.02, 1.4, k.flat(Color(0.2, 0.2, 0.2)))
	k.box(Vector3(2.4, 1.45, z + 0.3), Vector3(0.3, 0.25, 0.3), k.glow(Color(1.0, 0.25, 0.3), 1.5))
	k.omni(Vector3(2.4, 1.4, z + 0.8), Color(1.0, 0.25, 0.35), 1.6, 5.0, true)
	k.omni(Vector3(9.8, 1.8, z + 0.8), Color(0.35, 0.45, 1.0), 1.3, 5.0, true)
	k.poster(10.9, 1.7, z + 0.01, 0.6, 0.85, Color(0.1, 0.1, 0.12), Color(0.9, 0.3, 0.5))
	k.poster(3.8, 1.9, z + 0.01, 0.5, 0.7, Color(0.85, 0.8, 0.7), Color(0.2, 0.3, 0.4))
	# hallway she leaves through, lit warm
	k.blk(Vector3(11.4, 0, z), Vector3(12.8, 2.2, z + 0.06), trim)
	k.blk(Vector3(11.55, 0, z + 0.06), Vector3(12.65, 2.1, z + 0.07), k.glow(Color(0.95, 0.72, 0.45), 0.5))
	k.omni(Vector3(12.1, 1.7, z + 0.5), Color(1.0, 0.72, 0.45), 1.0, 4.0)
	k.blk(Vector3(-1.6, 0, -2.6), Vector3(14.9, 0.015, -0.3), k.mat("carpet", Color(0.3, 0.2, 0.15), Color(0.5, 0.4, 0.3)), false)


# ------------------------------------------------------------------ Aurora's bedroom (flashback)

func bedroom(k: Kit) -> void:
	k.tint = Color(0.95, 0.86, 0.8)
	k.env({"ambient": Color(0.35, 0.35, 0.45), "ambient_energy": 0.32, "haze": 0.015,
		"haze_color": Color(0.9, 0.85, 0.8), "fog": Color(0.1, 0.09, 0.1)})
	var depth := 2.9
	var h := 2.6
	var z := -depth
	var wood := k.mat("planks", Color(0.55, 0.42, 0.3), Color(0.42, 0.3, 0.2), 0.55)
	var white := k.flat(Color(0.85, 0.83, 0.78), 0.6)
	_room(k, depth, h, k.mat("noise", Color(0.38, 0.44, 0.52), Color(0.33, 0.38, 0.46)), wood,
		k.mat("noise", Color(0.75, 0.74, 0.7), Color(0.68, 0.67, 0.64)))
	k.vignette = 0.55
	k.baseboard(-1.6, k.w() + 1.6, z, white)

	# bed against the wall
	k.blk(Vector3(-0.4, 0, z), Vector3(2.4, 1.1, z + 0.1), white)  # headboard
	k.blk(Vector3(-0.4, 0, z + 0.1), Vector3(2.4, 0.35, z + 2.0), white)
	k.blk(Vector3(-0.35, 0.35, z + 0.1), Vector3(2.35, 0.55, z + 2.0), k.flat(Color(0.9, 0.88, 0.84), 0.9))
	k.blk(Vector3(-0.4, 0.5, z + 0.7), Vector3(2.4, 0.62, z + 2.05), k.mat("carpet", Color(0.55, 0.3, 0.35), Color(0.7, 0.45, 0.45)))
	k.blk(Vector3(-0.2, 0.55, z + 0.15), Vector3(0.9, 0.72, z + 0.6), k.flat(Color(0.92, 0.9, 0.86), 0.9))
	k.blk(Vector3(1.05, 0.55, z + 0.15), Vector3(2.2, 0.72, z + 0.6), k.flat(Color(0.92, 0.9, 0.86), 0.9))
	# nightstand and lamp: the only warm light
	k.blk(Vector3(2.55, 0, z + 0.05), Vector3(3.15, 0.6, z + 0.5), wood)
	k.box(Vector3(2.85, 0.75, z + 0.25), Vector3(0.2, 0.3, 0.2), k.flat(Color(0.3, 0.35, 0.4), 0.3))
	k.box(Vector3(2.85, 1.0, z + 0.25), Vector3(0.36, 0.22, 0.36), k.glow(Color(1.0, 0.78, 0.5), 1.2))
	k.omni(Vector3(2.85, 1.05, z + 0.6), Color(1.0, 0.72, 0.45), 1.6, 5.5, true)
	# rainy night window, moonlight through it
	k.window(4.2, 5.6, 1.0, 2.0, z + 0.02, Color(0.12, 0.16, 0.25), white, true, 0.6)
	k.spot(Vector3(4.9, 1.5, z - 0.5), Vector3(5.5, 0, -0.4), Color(0.5, 0.6, 0.85), 1.4, 7.0, 30.0, true, 0.6)
	k.blk(Vector3(4.0, 2.05, z + 0.05), Vector3(5.8, 2.1, z + 0.1), k.flat(Color(0.2, 0.2, 0.2)))
	k.blk(Vector3(4.05, 1.1, z + 0.08), Vector3(4.4, 2.05, z + 0.12), k.mat("carpet", Color(0.75, 0.6, 0.55), Color(0.6, 0.45, 0.4)))
	k.blk(Vector3(5.4, 1.1, z + 0.08), Vector3(5.75, 2.05, z + 0.12), k.mat("carpet", Color(0.75, 0.6, 0.55), Color(0.6, 0.45, 0.4)))
	# desk, chair, corkboard of photos
	k.table(6.4, 8.3, z + 0.05, z + 0.7, 0.75, wood, wood)
	k.goods(6.5, 7.4, 0.75, z + 0.1, z + 0.4, [Color(0.6, 0.2, 0.2), Color(0.2, 0.3, 0.5), Color(0.85, 0.82, 0.7)], 0.25)
	k.blk(Vector3(7.6, 0.75, z + 0.2), Vector3(8.1, 0.77, z + 0.55), white)
	k.chair(7.4, z + 1.05, wood, 1.0)
	k.blk(Vector3(6.5, 1.15, z), Vector3(8.2, 2.0, z + 0.04), k.mat("noise", Color(0.65, 0.5, 0.35), Color(0.5, 0.38, 0.25)))
	for j in 7:
		k.blk(Vector3(6.6 + (j % 4) * 0.4, 1.25 + (j / 4) * 0.35, z + 0.04), Vector3(6.88 + (j % 4) * 0.4, 1.47 + (j / 4) * 0.35, z + 0.05),
			k.mat("noise", Color(0.9, 0.88, 0.8), Color(0.3, 0.3, 0.35), 0.8, 0.0, 8), false)
	# dresser and mirror, posters, closet
	k.blk(Vector3(9.3, 0, z + 0.05), Vector3(10.9, 1.1, z + 0.6), white)
	for j in 3:
		k.blk(Vector3(9.4, 0.12 + j * 0.33, z + 0.6), Vector3(10.8, 0.4 + j * 0.33, z + 0.62), k.flat(Color(0.8, 0.78, 0.72), 0.6))
	k.blk(Vector3(9.6, 1.3, z + 0.02), Vector3(10.6, 2.2, z + 0.05), k.flat(Color(0.55, 0.6, 0.65), 0.05, 0.9))
	k.goods(9.4, 10.8, 1.1, z + 0.1, z + 0.4, [Color(0.85, 0.6, 0.65), Color(0.3, 0.3, 0.3), Color(0.9, 0.9, 0.85)], 0.2, true)
	k.poster(3.6, 1.95, z + 0.01, 0.5, 0.7, Color(0.15, 0.12, 0.2), Color(0.85, 0.6, 0.3))
	k.poster(12.3, 1.7, z + 0.01, 0.7, 0.9, Color(0.9, 0.85, 0.75), Color(0.25, 0.5, 0.45))
	k.blk(Vector3(13.2, 0, z), Vector3(14.6, 2.15, z + 0.06), white)
	k.blk(Vector3(13.3, 0, z + 0.06), Vector3(14.5, 2.08, z + 0.09), k.mat("vplanks", Color(0.85, 0.83, 0.78), Color(0.7, 0.68, 0.64)))
	# fairy lights over the bed
	for j in 18:
		k.box(Vector3(-0.6 + j * 0.2, 2.1 - absf(sin(j * 0.6)) * 0.12, z + 0.05), Vector3(0.04, 0.04, 0.04), k.glow(Color(1.0, 0.85, 0.55), 4.0), false)
	k.omni(Vector3(1.0, 2.0, z + 0.4), Color(1.0, 0.82, 0.55), 0.5, 3.0)
	k.blk(Vector3(2.8, 0, -1.9), Vector3(6.2, 0.015, -0.3), k.mat("carpet", Color(0.7, 0.68, 0.62), Color(0.55, 0.52, 0.5)), false)


# ------------------------------------------------------------------ corner store (flashback)

func corner_store(k: Kit) -> void:
	k.tint = Color(0.9, 1.0, 0.94)
	k.env({"ambient": Color(0.55, 0.62, 0.58), "ambient_energy": 0.32, "haze": 0.008, "fog": Color(0.2, 0.22, 0.2)})
	var depth := 4.0
	var h := 3.0
	var z := -depth
	var dark := k.flat(Color(0.15, 0.16, 0.17), 0.4, 0.6)
	_room(k, depth, h, k.mat("noise", Color(0.7, 0.7, 0.62), Color(0.62, 0.62, 0.55)),
		k.mat("tile", Color(0.75, 0.74, 0.7), Color(0.52, 0.56, 0.52), 0.25),
		k.mat("ceiling", Color(0.52, 0.52, 0.5), Color(0.38, 0.38, 0.37)))
	k.baseboard(-1.6, k.w() + 1.6, z, k.flat(Color(0.3, 0.3, 0.28)))

	# drink coolers along the back wall
	var drinks := [Color(0.85, 0.1, 0.1), Color(0.1, 0.35, 0.8), Color(0.2, 0.7, 0.2), Color(0.95, 0.75, 0.1), Color(0.95, 0.95, 0.9), Color(0.5, 0.1, 0.5)]
	k.blk(Vector3(-1.4, 0, z), Vector3(6.4, 2.3, z + 0.05), k.glow(Color(0.85, 0.95, 1.0), 0.7))
	for row in 5:
		var y := 0.15 + row * 0.42
		k.blk(Vector3(-1.4, y - 0.03, z + 0.05), Vector3(6.4, y, z + 0.6), k.flat(Color(0.7, 0.72, 0.74), 0.3, 0.6), false)
		if row < 5:
			k.goods(-1.3, 6.3, y, z + 0.15, z + 0.5, drinks, 0.3, true)
	for j in 7:
		k.blk(Vector3(-1.4 + j * 1.3, 0, z + 0.6), Vector3(-1.32 + j * 1.3, 2.3, z + 0.66), dark)
		k.box(Vector3(-0.85 + j * 1.3, 1.2, z + 0.7), Vector3(0.04, 0.4, 0.05), k.flat(Color(0.75, 0.75, 0.75), 0.3, 0.9))
	k.blk(Vector3(-1.4, 2.3, z), Vector3(6.4, 3.0, z + 0.7), dark)
	k.blk(Vector3(-1.4, 0, z + 0.6), Vector3(6.4, 0.12, z + 0.7), dark)
	k.words("COLD BEER", Vector3(2.5, 2.62, z + 0.72), Color(0.35, 0.7, 1.0), 26, 3.0, 0.8)
	k.omni(Vector3(2.5, 1.2, z + 1.2), Color(0.85, 0.95, 1.0), 1.0, 5.0)

	# a gondola of chips and candy
	var snacks := [Color(0.95, 0.75, 0.1), Color(0.9, 0.2, 0.15), Color(0.2, 0.5, 0.9), Color(0.3, 0.75, 0.3), Color(0.9, 0.5, 0.15), Color(0.6, 0.2, 0.6)]
	k.blk(Vector3(1.2, 0, -2.3), Vector3(5.0, 0.15, -1.6), k.flat(Color(0.85, 0.85, 0.82), 0.6))
	k.blk(Vector3(1.2, 0, -1.98), Vector3(5.0, 1.5, -1.92), k.flat(Color(0.85, 0.85, 0.82), 0.6))
	for row in 3:
		var y := 0.15 + row * 0.45
		k.blk(Vector3(1.2, y - 0.03, -1.92), Vector3(5.0, y, -1.6), k.flat(Color(0.85, 0.85, 0.82), 0.6), false)
		k.goods(1.25, 4.95, y, -1.88, -1.65, snacks, 0.35)

	# counter with the register, cigarettes behind it
	var counter := k.mat("vplanks", Color(0.55, 0.45, 0.32), Color(0.42, 0.33, 0.22), 0.5)
	k.blk(Vector3(8.8, 0, -1.6), Vector3(12.6, 1.0, -0.6), counter)
	k.blk(Vector3(8.7, 1.0, -1.65), Vector3(12.7, 1.05, -0.55), k.flat(Color(0.3, 0.3, 0.3), 0.25))
	k.blk(Vector3(10.6, 1.05, -1.3), Vector3(11.2, 1.3, -0.85), k.flat(Color(0.2, 0.2, 0.22), 0.4))
	k.blk(Vector3(10.65, 1.3, -1.3), Vector3(11.15, 1.45, -1.2), k.glow(Color(0.2, 1.0, 0.4), 1.5))
	k.blk(Vector3(9.0, 1.05, -1.3), Vector3(9.7, 1.6, -1.0), k.glow(Color(0.95, 0.85, 0.5), 0.5))
	k.blk(Vector3(8.6, 1.1, z), Vector3(12.8, 2.5, z + 0.35), dark)
	for row in 4:
		k.goods(8.7, 12.7, 1.15 + row * 0.33, z + 0.05, z + 0.3, [Color(0.95, 0.95, 0.9), Color(0.8, 0.15, 0.1), Color(0.2, 0.3, 0.6), Color(0.9, 0.8, 0.2)], 0.2)
	k.words("OPEN", Vector3(7.4, 2.3, z + 0.05), Color(1.0, 0.3, 0.35), 22, 3.5, 0.8)
	k.words("LOTTO", Vector3(13.8, 2.4, z + 0.05), Color(0.95, 0.85, 0.2), 18, 1.0)
	k.blk(Vector3(4.5, 0, -0.8), Vector3(7.5, 0.01, -0.2), k.flat(Color(0.15, 0.15, 0.17), 0.9), false)
	k.tubes(0.0, 5.0, h - 0.08, -1.0, Color(0.88, 1.0, 0.92), 1.0)
	k.tubes(7.0, 12.0, h - 0.08, -1.0, Color(0.88, 1.0, 0.92), 1.0)
	k.tubes(2.0, 10.0, h - 0.08, -2.9, Color(0.88, 1.0, 0.92), 0.6)


# ------------------------------------------------------------------ Rosie's diner

func diner(k: Kit) -> void:
	k.tint = Color(1.0, 0.92, 0.84)
	k.env({"ambient": Color(0.55, 0.45, 0.38), "ambient_energy": 0.3, "haze": 0.015,
		"haze_color": Color(0.95, 0.85, 0.75), "fog": Color(0.15, 0.12, 0.1)})
	var depth := 3.6
	var h := 3.0
	var z := -depth
	var chrome := k.flat(Color(0.75, 0.76, 0.78), 0.15, 1.0)
	var vinyl := k.flat(Color(0.62, 0.1, 0.1), 0.35)
	_room(k, depth, h, k.mat("noise", Color(0.82, 0.74, 0.58), Color(0.75, 0.67, 0.52)),
		k.mat("tile", Color(0.85, 0.84, 0.8), Color(0.12, 0.12, 0.13), 0.22),
		k.mat("ceiling", Color(0.52, 0.5, 0.46), Color(0.38, 0.36, 0.33)))
	k.wainscot(-1.6, k.w() + 1.6, z, 1.0, k.mat("tile", Color(0.85, 0.85, 0.8), Color(0.3, 0.58, 0.55), 0.3, 0.0, 16), chrome)

	# the big window over the booths, rainy night outside, neon on the wall
	k.window(-1.2, 7.6, 1.15, 2.35, z + 0.02, Color(0.09, 0.12, 0.19), chrome, true, 0.7)
	k.words("ROSIE'S", Vector3(11.8, 2.4, z + 0.04), Color(1.0, 0.35, 0.5), 26, 3.5, 1.2)
	k.words("OPEN 24 HRS", Vector3(1.65, 2.62, z + 0.04), Color(0.4, 0.9, 0.95), 12, 2.5, 0.6)

	# booths under the window
	for bx in [-1.0, 1.9, 4.8]:
		k.blk(Vector3(bx, 0, z + 0.05), Vector3(bx + 0.55, 0.45, z + 1.25), vinyl)
		k.blk(Vector3(bx, 0.45, z + 0.05), Vector3(bx + 0.18, 1.2, z + 1.25), vinyl)
		k.blk(Vector3(bx + 1.85, 0, z + 0.05), Vector3(bx + 2.4, 0.45, z + 1.25), vinyl)
		k.blk(Vector3(bx + 2.22, 0.45, z + 0.05), Vector3(bx + 2.4, 1.2, z + 1.25), vinyl)
		k.blk(Vector3(bx + 0.65, 0.72, z + 0.05), Vector3(bx + 1.75, 0.76, z + 1.1), k.flat(Color(0.88, 0.86, 0.8), 0.3))
		k.blk(Vector3(bx + 0.65, 0.7, z + 1.08), Vector3(bx + 1.75, 0.76, z + 1.12), chrome)
		k.cyl(Vector3(bx + 1.2, 0, z + 0.6), 0.04, 0.72, chrome)
		k.cyl(Vector3(bx + 1.0, 0.76, z + 0.3), 0.04, 0.1, k.flat(Color(0.95, 0.95, 0.92), 0.3))
		k.cyl(Vector3(bx + 1.45, 0.76, z + 0.25), 0.03, 0.12, k.flat(Color(0.8, 0.15, 0.1), 0.3))
		k.pendant(Vector3(bx + 1.2, 2.15, z + 0.7), h, Color(1.0, 0.8, 0.5), 1.0, 4.5, k.flat(Color(0.55, 0.08, 0.08), 0.4))

	# jukebox
	k.blk(Vector3(7.9, 0, z + 0.05), Vector3(8.8, 1.5, z + 0.65), k.flat(Color(0.35, 0.18, 0.1), 0.3))
	k.blk(Vector3(8.0, 0.9, z + 0.65), Vector3(8.7, 1.4, z + 0.67), k.glow(Color(1.0, 0.6, 0.25), 1.5))
	for j in 3:
		k.blk(Vector3(8.0, 0.2 + j * 0.2, z + 0.65), Vector3(8.7, 0.25 + j * 0.2, z + 0.67), k.glow(Color(0.3, 0.9, 0.85), 2.0))
	k.omni(Vector3(8.35, 1.0, z + 1.1), Color(1.0, 0.6, 0.3), 0.7, 3.0)

	# counter and stools, pie case and coffee behind
	k.blk(Vector3(9.4, 0, -1.6), Vector3(16.5, 1.0, -1.0), k.mat("tile", Color(0.3, 0.58, 0.55), Color(0.25, 0.5, 0.47), 0.3, 0.0, 16))
	k.blk(Vector3(9.3, 1.0, -1.7), Vector3(16.5, 1.06, -0.92), k.flat(Color(0.88, 0.86, 0.8), 0.2))
	k.blk(Vector3(9.3, 0.95, -0.94), Vector3(16.5, 1.0, -0.9), chrome)
	for sx in [10.0, 11.0, 12.0, 13.0, 14.0]:
		k.stool(sx, -0.55, vinyl, chrome)
	k.blk(Vector3(9.6, 0.9, z), Vector3(15.8, 1.0, z + 0.6), chrome)
	k.blk(Vector3(9.8, 1.0, z + 0.05), Vector3(11.4, 1.6, z + 0.55), k.glow(Color(1.0, 0.88, 0.65), 0.6))
	k.goods(9.9, 11.3, 1.05, z + 0.15, z + 0.45, [Color(0.85, 0.55, 0.3), Color(0.6, 0.15, 0.2), Color(0.95, 0.9, 0.8)], 0.18)
	k.blk(Vector3(12.0, 1.0, z + 0.05), Vector3(13.0, 1.8, z + 0.5), k.flat(Color(0.2, 0.2, 0.22), 0.3, 0.7))
	k.cyl(Vector3(12.3, 1.0, z + 0.4), 0.1, 0.2, k.glow(Color(0.25, 0.12, 0.05), 0.3))
	k.cyl(Vector3(12.7, 1.0, z + 0.4), 0.1, 0.2, k.glow(Color(0.25, 0.12, 0.05), 0.3))
	k.blk(Vector3(13.5, 1.6, z), Vector3(15.6, 2.5, z + 0.05), k.flat(Color(0.1, 0.1, 0.1), 0.6))
	k.words("MENU", Vector3(14.55, 2.32, z + 0.06), Color(0.95, 0.95, 0.9), 24)
	for j in 4:
		k.blk(Vector3(13.7, 1.75 + j * 0.12, z + 0.05), Vector3(15.3 - (j % 2) * 0.3, 1.78 + j * 0.12, z + 0.06), k.flat(Color(0.85, 0.85, 0.8)), false)
	k.tubes(9.6, 15.0, h - 0.08, -1.3, Color(1.0, 0.95, 0.85), 0.8)


# ------------------------------------------------------------------ the Lion's Den

func lions_den(k: Kit) -> void:
	k.tint = Color(0.95, 0.8, 0.9)
	k.env({"ambient": Color(0.3, 0.22, 0.3), "ambient_energy": 0.38, "haze": 0.035,
		"haze_color": Color(0.85, 0.75, 0.85), "fog": Color(0.08, 0.05, 0.07), "glow": 1.0, "saturation": 0.95})
	var depth := 3.6
	var h := 3.3
	var z := -depth
	var wood := k.mat("planks", Color(0.22, 0.14, 0.09), Color(0.15, 0.09, 0.06), 0.35)
	var panel := k.mat("vplanks", Color(0.25, 0.15, 0.09), Color(0.18, 0.1, 0.06), 0.5)
	var brass := k.flat(Color(0.7, 0.55, 0.25), 0.25, 1.0)
	var black := k.flat(Color(0.04, 0.04, 0.05), 0.7)
	_room(k, depth, h, k.mat("brick", Color(0.36, 0.17, 0.13), Color(0.18, 0.14, 0.12)), wood, black)
	k.wainscot(-1.6, k.w() + 1.6, z, 1.0, panel, wood)
	# ducts and beams in the dark ceiling
	k.blk(Vector3(-1.6, h - 0.4, -0.9), Vector3(k.w() + 1.6, h - 0.05, -0.5), k.flat(Color(0.25, 0.25, 0.27), 0.4, 0.7))
	# TV over the bar with a basketball game on
	k.blk(Vector3(7.95, 2.65, -1.42), Vector3(8.0, h, -1.37), black)
	k.blk(Vector3(7.4, 2.05, -1.5), Vector3(8.7, 2.7, -1.35), black)
	k.blk(Vector3(7.47, 2.11, -1.35), Vector3(8.63, 2.64, -1.34), k.glow(Color(0.75, 0.5, 0.3), 0.9, k.img("tile", Color(0.75, 0.5, 0.3), Color(0.7, 0.45, 0.28), 16)))
	k.omni(Vector3(8.05, 2.2, -0.9), Color(0.85, 0.65, 0.45), 0.6, 3.0)
	for i in 6:
		k.blk(Vector3(-1.0 + i * 3.2, h - 0.3, z), Vector3(-0.8 + i * 3.2, h, 12), black, false)

	# back bar: mirror, lit shelves of bottles
	k.blk(Vector3(3.8, 1.0, z + 0.02), Vector3(12.6, 2.6, z + 0.05), k.flat(Color(0.35, 0.38, 0.42), 0.04, 0.95))
	k.blk(Vector3(3.6, 0, z), Vector3(12.8, 1.0, z + 0.55), panel)
	var liquor := [Color(0.6, 0.35, 0.1), Color(0.2, 0.45, 0.2), Color(0.85, 0.85, 0.8), Color(0.55, 0.1, 0.1), Color(0.2, 0.3, 0.6), Color(0.8, 0.6, 0.2)]
	for row in 3:
		var y := 1.05 + row * 0.5
		k.blk(Vector3(3.8, y - 0.04, z + 0.05), Vector3(12.6, y, z + 0.3), k.flat(Color(0.3, 0.3, 0.32), 0.2, 0.8), false)
		k.blk(Vector3(3.8, y - 0.06, z + 0.28), Vector3(12.6, y - 0.04, z + 0.3), k.glow(Color(1.0, 0.65, 0.3), 2.0), false)
		k.bottles(3.9, 12.5, y, z + 0.17, liquor)
	k.omni(Vector3(8.2, 1.6, z + 0.8), Color(1.0, 0.6, 0.3), 1.2, 5.0)

	# the bar itself
	k.blk(Vector3(3.4, 0, -1.7), Vector3(13.2, 1.05, -1.1), panel)
	k.blk(Vector3(3.3, 1.05, -1.8), Vector3(13.3, 1.12, -1.0), wood)
	k.blk(Vector3(3.4, 0.1, -1.1), Vector3(13.2, 0.14, -1.0), brass)
	for tx in [6.0, 6.25, 6.5, 9.6, 9.85]:
		k.blk(Vector3(tx, 1.12, -1.6), Vector3(tx + 0.05, 1.45, -1.55), brass)
		k.box(Vector3(tx + 0.025, 1.5, -1.57), Vector3(0.06, 0.12, 0.06), k.flat(Color(0.1, 0.1, 0.1)))
	for j in 5:
		k.cyl(Vector3(4.2 + j * 1.9, 1.12, -1.3), 0.035, 0.13, k.glow(Color(0.9, 0.7, 0.2), 0.4))
	for sx in [4.4, 5.6, 7.4, 8.6, 10.4, 11.6]:
		k.stool(sx, -0.6, k.flat(Color(0.3, 0.05, 0.08), 0.4), k.flat(Color(0.12, 0.12, 0.13), 0.3, 0.8))

	# neon and a pride flag
	k.words("LION'S DEN", Vector3(5.6, 2.95, z + 0.06), Color(1.0, 0.4, 0.8), 24, 4.0, 2.0)
	k.words("BEER", Vector3(13.8, 2.1, z + 0.06), Color(0.4, 0.7, 1.0), 20, 3.0, 1.0)
	var flag := [Color(0.85, 0.1, 0.1), Color(0.95, 0.5, 0.1), Color(0.95, 0.85, 0.1), Color(0.1, 0.6, 0.2), Color(0.15, 0.3, 0.8), Color(0.5, 0.15, 0.6)]
	for j in 6:
		k.blk(Vector3(1.0, 2.55 - j * 0.15, z + 0.03), Vector3(3.0, 2.7 - j * 0.15, z + 0.04), k.flat(flag[j], 0.9), false)

	# pool table under a green lamp
	k.blk(Vector3(0.1, 0.7, -2.8), Vector3(3.0, 0.82, -1.3), k.mat("noise", Color(0.08, 0.38, 0.2), Color(0.05, 0.3, 0.15), 0.95))
	k.blk(Vector3(0.0, 0.7, -2.9), Vector3(3.1, 0.88, -2.8), wood)
	k.blk(Vector3(0.0, 0.7, -1.3), Vector3(3.1, 0.88, -1.2), wood)
	k.blk(Vector3(0.2, 0, -2.7), Vector3(2.9, 0.7, -1.4), panel)
	for j in 6:
		k.box(Vector3(0.6 + k.rng.randf() * 2.0, 0.86, -2.6 + k.rng.randf() * 1.1), Vector3(0.06, 0.06, 0.06), k.flat(flag[j], 0.2))
	k.pendant(Vector3(1.55, 2.0, -2.05), h, Color(0.9, 1.0, 0.75), 1.6, 4.0, k.flat(Color(0.1, 0.35, 0.15), 0.4))
	# back door out to the lot
	k.blk(Vector3(-1.55, 0, z), Vector3(-0.3, 2.25, z + 0.07), k.flat(Color(0.12, 0.12, 0.13), 0.4, 0.6))
	k.blk(Vector3(-1.45, 0, z + 0.07), Vector3(-0.4, 2.15, z + 0.1), k.mat("metal", Color(0.3, 0.32, 0.3), Color(0.2, 0.21, 0.2), 0.45, 0.5))
	k.blk(Vector3(-1.4, 1.0, z + 0.1), Vector3(-0.45, 1.06, z + 0.16), k.flat(Color(0.6, 0.6, 0.6), 0.3, 0.9))
	k.blk(Vector3(-1.2, 2.35, z), Vector3(-0.6, 2.6, z + 0.08), k.flat(Color(0.05, 0.05, 0.05)))
	k.words("EXIT", Vector3(-0.9, 2.47, z + 0.09), Color(1.0, 0.2, 0.15), 10, 3.0, 0.5)

	# jukebox playing that song
	k.blk(Vector3(13.6, 0, z + 0.1), Vector3(14.6, 1.6, z + 0.75), k.flat(Color(0.3, 0.1, 0.25), 0.3))
	k.blk(Vector3(13.7, 1.0, z + 0.75), Vector3(14.5, 1.5, z + 0.77), k.glow(Color(1.0, 0.4, 0.8), 2.0))
	for j in 3:
		k.blk(Vector3(13.7, 0.2 + j * 0.22, z + 0.75), Vector3(14.5, 0.26 + j * 0.22, z + 0.77), k.glow(Color(0.4, 0.8, 1.0), 2.5))
	k.omni(Vector3(14.1, 1.0, z + 1.3), Color(1.0, 0.4, 0.8), 0.9, 3.5)
	k.spot(Vector3(8.2, h - 0.3, -0.5), Vector3(8.2, 0, -1.2), Color(1.0, 0.75, 0.5), 2.0, 5.0, 45.0, true, 1.5)
	k.spot(Vector3(3.0, h - 0.3, 0.5), Vector3(3.0, 0, -0.5), Color(0.9, 0.35, 0.7), 1.5, 5.0, 35.0, false, 1.5)
	k.spot(Vector3(11.5, h - 0.3, 0.5), Vector3(11.5, 0, -0.5), Color(0.4, 0.5, 1.0), 1.5, 5.0, 35.0, false, 1.5)


# ------------------------------------------------------------------ the lot behind the Lion's Den

func lot(k: Kit) -> void:
	k.width_px = 560
	k.tint = Color(0.82, 0.86, 1.0)
	k.env({"bg": Color(0.03, 0.04, 0.07), "ambient": Color(0.3, 0.36, 0.5), "ambient_energy": 0.7,
		"haze": 0.02, "haze_color": Color(0.7, 0.75, 0.85), "fog": Color(0.04, 0.05, 0.08), "fog_density": 0.02, "glow": 1.0})
	k.sun(Vector3(-40, 25, 0), Color(0.45, 0.55, 0.8), 0.3, false)
	k.omni(Vector3(4.0, 3.0, 2.0), Color(0.5, 0.58, 0.8), 1.2, 12.0)
	var asphalt := k.mat("noise", Color(0.14, 0.14, 0.15), Color(0.08, 0.08, 0.09), 0.12, 0.25)
	k.blk(Vector3(-40, -0.3, -80), Vector3(60, 0, 14), asphalt)
	var brick := k.mat("brick", Color(0.46, 0.24, 0.18), Color(0.24, 0.2, 0.18), 0.4)
	var zw := -1.8
	var corner := 9.2
	# the bar's back wall, wet brick, with a roof cap
	k.blk(Vector3(-14, 0, -14), Vector3(corner, 4.6, zw), brick)
	k.blk(Vector3(-14.1, 4.6, -14.1), Vector3(corner + 0.1, 4.8, zw + 0.12), k.flat(Color(0.3, 0.3, 0.3), 0.4, 0.5))
	k.blk(Vector3(-14, 0, zw), Vector3(corner, 0.3, zw + 0.05), k.flat(Color(0.2, 0.2, 0.2), 0.5))
	# back door Aurora comes out of, caged bulb over it
	k.blk(Vector3(2.35, 0, zw), Vector3(3.55, 2.25, zw + 0.06), k.flat(Color(0.25, 0.25, 0.25), 0.4, 0.6))
	k.blk(Vector3(2.45, 0, zw + 0.06), Vector3(3.45, 2.15, zw + 0.1), k.mat("metal", Color(0.3, 0.38, 0.33), Color(0.2, 0.25, 0.22), 0.4, 0.5))
	k.box(Vector3(3.3, 1.05, zw + 0.14), Vector3(0.18, 0.04, 0.08), k.flat(Color(0.6, 0.6, 0.6), 0.3, 0.9))
	k.box(Vector3(2.95, 2.5, zw + 0.15), Vector3(0.14, 0.18, 0.14), k.glow(Color(1.0, 0.8, 0.45), 4.0))
	k.spot(Vector3(2.95, 2.45, zw + 0.3), Vector3(3.2, 0, 0.6), Color(1.0, 0.78, 0.45), 5.0, 7.0, 60.0, true, 1.2)
	# pipes, a vent, crates, the dumpster
	k.blk(Vector3(0.9, 0, zw), Vector3(1.0, 4.6, zw + 0.12), k.flat(Color(0.35, 0.35, 0.36), 0.4, 0.7))
	k.blk(Vector3(-3.4, 2.8, zw), Vector3(-2.4, 3.5, zw + 0.5), k.mat("metal", Color(0.5, 0.5, 0.5), Color(0.35, 0.35, 0.35), 0.4, 0.7))
	k.blk(Vector3(-1.4, 0, zw + 0.1), Vector3(-0.6, 0.5, zw + 0.7), k.mat("vplanks", Color(0.45, 0.35, 0.22), Color(0.3, 0.22, 0.14)))
	k.blk(Vector3(-1.3, 0.5, zw + 0.15), Vector3(-0.7, 0.9, zw + 0.65), k.mat("vplanks", Color(0.45, 0.35, 0.22), Color(0.3, 0.22, 0.14)))
	k.blk(Vector3(5.3, 0.15, zw + 0.05), Vector3(7.5, 1.35, zw + 1.2), k.mat("metal", Color(0.12, 0.3, 0.18), Color(0.08, 0.18, 0.1), 0.45, 0.5))
	k.blk(Vector3(5.25, 1.35, zw + 0.02), Vector3(7.55, 1.45, zw + 1.25), k.flat(Color(0.05, 0.08, 0.06), 0.5))
	# the neon sign near the corner that half lights Roy
	k.blk(Vector3(5.6, 3.0, zw), Vector3(9.0, 3.8, zw + 0.1), k.flat(Color(0.05, 0.05, 0.06), 0.5))
	k.words("LION'S DEN", Vector3(7.3, 3.4, zw + 0.12), Color(1.0, 0.4, 0.8), 26, 4.0, 0.0)
	k.omni(Vector3(8.4, 2.6, 0.8), Color(1.0, 0.3, 0.7), 2.2, 6.0, true)
	# beyond the corner: the lot, a streetlight, parked cars, firs
	k.blk(Vector3(corner, 0, -14), Vector3(corner + 0.05, 4.6, zw), brick)
	k.cyl(Vector3(14.5, 0, -4.0), 0.09, 6.5, k.flat(Color(0.3, 0.3, 0.32), 0.5, 0.7))
	k.blk(Vector3(13.9, 6.3, -4.2), Vector3(14.6, 6.45, -3.8), k.flat(Color(0.3, 0.3, 0.32), 0.5, 0.7))
	k.blk(Vector3(13.95, 6.25, -4.15), Vector3(14.4, 6.3, -3.85), k.glow(Color(1.0, 0.62, 0.25), 5.0))
	k.spot(Vector3(14.2, 6.2, -4.0), Vector3(14.2, 0, -3.0), Color(1.0, 0.6, 0.25), 6.0, 12.0, 38.0, true, 2.5)
	k.car(Vector3(12.0, 0, -6.5), Color(0.5, 0.48, 0.45), 4.4)
	k.car(Vector3(18.0, 0, -6.8), Color(0.15, 0.2, 0.3), 4.8, true)
	k.car(Vector3(20.5, 0, -2.6), Color(0.35, 0.08, 0.06), 4.2)
	for px_ in [11.0, 16.0]:
		k.puddle(px_, px_ + 2.0, -2.5, -1.2)
	k.puddle(3.5, 5.0, -1.4, -0.6)
	for j in 6:
		k.blk(Vector3(10.5 + j * 2.6, 0, -9.0), Vector3(10.6 + j * 2.6, 0.012, -4.0), k.flat(Color(0.7, 0.7, 0.62), 0.6), false)
	for j in 30:
		k.tree(8 + j * 1.6 + k.rng.randf() * 1.2, -22 - k.rng.randf() * 10, 2.0 + k.rng.randf() * 0.8)
	k.rain3d(Vector3(10, 0, -4), Vector3(14, 3.5, 6), 1400, Color(0.7, 0.75, 0.85, 0.35))


# ------------------------------------------------------------------ the Flores ranch

func ranch(k: Kit) -> void:
	k.width_px = 1280
	k.tint = Color(0.92, 0.95, 0.98)
	k.env({"bg": Color(0.6, 0.65, 0.68), "ambient": Color(0.55, 0.6, 0.64), "ambient_energy": 0.5,
		"fog": Color(0.6, 0.65, 0.68), "fog_density": 0.01, "haze": 0.008, "haze_color": Color(0.85, 0.88, 0.9)})
	k.sun(Vector3(-55, -35, 0), Color(0.82, 0.88, 0.92), 0.85)
	var grass := k.mat("noise", Color(0.3, 0.36, 0.22), Color(0.22, 0.27, 0.15), 0.8)
	var gravel := k.mat("noise", Color(0.45, 0.42, 0.36), Color(0.3, 0.28, 0.24), 0.6)
	k.blk(Vector3(-60, -0.3, -160), Vector3(100, 0, 14), grass)
	k.blk(Vector3(-60, 0, -1.3), Vector3(23, 0.01, 3.0), gravel, false)
	for j in 6:
		k.puddle(-4 + j * 4.4 + k.rng.randf(), -3 + j * 4.4 + k.rng.randf() * 1.5, -1.0, -0.4)

	# far hills and tree line (painted), then real firs
	var sky := k.sprite(R + "sky.png", Vector3(16, -60, -420), 0.9, false)
	sky.modulate = Color(1.05, 1.05, 1.05)
	k.sprite(R + "hills.png", Vector3(16, -10, -200), 4.2, false)
	k.sprite(R + "treeline.png", Vector3(16, -2, -75), 10.0, false)
	for j in 40:
		k.tree(-20 + j * 1.9 + k.rng.randf() * 1.5, -24 - k.rng.randf() * 14, 2.0 + k.rng.randf())

	# fence along the pasture
	var post := k.mat("vplanks", Color(0.42, 0.34, 0.25), Color(0.3, 0.24, 0.17), 0.8)
	var fx := -20.0
	while fx < 10.0:
		k.blk(Vector3(fx, 0, -3.6), Vector3(fx + 0.14, 1.3, -3.46), post)
		fx += 2.4
	for fy in [0.55, 1.05]:
		k.blk(Vector3(-20, fy, -3.56), Vector3(10, fy + 0.12, -3.5), post)

	# stables
	var barn := k.mat("vplanks", Color(0.46, 0.19, 0.14), Color(0.32, 0.13, 0.1), 0.85)
	var tin := k.mat("metal", Color(0.45, 0.46, 0.47), Color(0.32, 0.33, 0.34), 0.45, 0.6)
	var white := k.flat(Color(0.85, 0.84, 0.8), 0.7)
	var sx0 := 10.5
	var sx1 := 19.5
	k.blk(Vector3(sx0, 0, -10), Vector3(sx1, 3.6, -3.4), barn)
	_gable(k, sx0, sx1, -10.4, -3.0, 3.6, 30.0, tin)
	_gable_end(k, sx0 + 0.05, -10, -3.4, 3.6, 30.0, barn)
	_gable_end(k, sx1 - 0.05, -10, -3.4, 3.6, 30.0, barn)
	k.blk(Vector3(13.0, 0, -3.42), Vector3(15.6, 2.8, -3.38), k.flat(Color(0.04, 0.03, 0.03), 0.9))
	k.blk(Vector3(12.85, 0, -3.4), Vector3(13.0, 2.95, -3.3), white)
	k.blk(Vector3(15.6, 0, -3.4), Vector3(15.75, 2.95, -3.3), white)
	k.blk(Vector3(12.85, 2.8, -3.4), Vector3(15.75, 2.95, -3.3), white)
	k.blk(Vector3(15.8, 0.05, -3.3), Vector3(17.2, 2.75, -3.2), barn)  # slid-open door
	k.blk(Vector3(15.8, 0.05, -3.2), Vector3(17.2, 0.15, -3.18), white)
	k.blk(Vector3(15.8, 2.65, -3.2), Vector3(17.2, 2.75, -3.18), white)
	k.blk(Vector3(13.4, 0, -6.0), Vector3(15.2, 0.8, -4.0), k.mat("noise", Color(0.78, 0.66, 0.35), Color(0.6, 0.48, 0.22)))
	k.omni(Vector3(14.3, 2.2, -4.2), Color(1.0, 0.8, 0.5), 0.8, 4.0)
	k.box(Vector3(14.3, 3.25, -3.3), Vector3(0.25, 0.2, 0.2), k.glow(Color(1.0, 0.85, 0.6), 1.0))
	var hay := k.mat("noise", Color(0.8, 0.68, 0.36), Color(0.62, 0.5, 0.25), 0.9)
	for j in 3:
		k.blk(Vector3(17.6 + j * 0.62, 0, -3.1), Vector3(18.2 + j * 0.62, 0.42, -2.3), hay)
	k.blk(Vector3(17.9, 0.42, -3.1), Vector3(18.5, 0.84, -2.3), hay)
	k.blk(Vector3(18.55, 0.42, -3.1), Vector3(19.15, 0.84, -2.3), hay)
	k.car(Vector3(7.0, 0, -6.0), Color(0.42, 0.25, 0.16), 5.0, true)   # Mike's old pickup

	# Mari's car on the drive
	marks["car"] = k.car(Vector3(20.6, 0, -1.4), Color(0.26, 0.42, 0.46), 4.2)

	# the farmhouse with its porch
	var siding := k.mat("siding", Color(0.74, 0.72, 0.66), Color(0.5, 0.48, 0.44), 0.8)
	var shingle := k.mat("shingle", Color(0.26, 0.23, 0.21), Color(0.15, 0.13, 0.12), 0.8)
	var hx0 := 22.4
	var hx1 := 33.0
	var hz := -2.8
	k.blk(Vector3(hx0, 0, -12), Vector3(hx1, 5.6, hz), siding)
	_gable(k, hx0, hx1, -12.4, hz + 0.4, 5.6, 32.0, shingle)
	_gable_end(k, hx0 + 0.05, -12, hz, 5.6, 32.0, siding)
	_gable_end(k, hx1 - 0.05, -12, hz, 5.6, 32.0, siding)
	k.blk(Vector3(hx0 - 0.3, 0, hz - 0.2), Vector3(hx1 + 0.3, 0.5, hz), k.flat(Color(0.45, 0.44, 0.42), 0.9))
	var door_x := 26.67
	k.blk(Vector3(door_x - 0.6, 0.45, hz), Vector3(door_x + 0.6, 2.75, hz + 0.08), white)
	k.blk(Vector3(door_x - 0.48, 0.45, hz + 0.08), Vector3(door_x + 0.48, 2.65, hz + 0.1), k.glow(Color(0.85, 0.65, 0.4), 0.35))
	k.blk(Vector3(door_x - 0.48, 0.45, hz + 0.1), Vector3(door_x - 0.42, 2.65, hz + 0.16), white)
	k.blk(Vector3(door_x + 0.42, 0.45, hz + 0.1), Vector3(door_x + 0.48, 2.65, hz + 0.16), white)
	k.blk(Vector3(door_x - 0.48, 1.5, hz + 0.1), Vector3(door_x + 0.48, 1.56, hz + 0.16), white)
	for wx in [23.6, 29.2, 31.0]:
		k.window(wx, wx + 1.2, 1.25, 2.4, hz + 0.02, Color(0.9, 0.7, 0.45), white, false, 0.5)
		k.blk(Vector3(wx - 0.45, 1.15, hz), Vector3(wx - 0.12, 2.5, hz + 0.08), k.flat(Color(0.2, 0.28, 0.25), 0.7))
		k.blk(Vector3(wx + 1.32, 1.15, hz), Vector3(wx + 1.65, 2.5, hz + 0.08), k.flat(Color(0.2, 0.28, 0.25), 0.7))
	for wx in [24.0, 29.6]:
		k.window(wx, wx + 0.9, 3.6, 4.6, hz + 0.02, Color(0.35, 0.38, 0.42), white, false, 0.3)
	k.omni(Vector3(door_x, 1.6, hz + 1.2), Color(1.0, 0.75, 0.45), 0.8, 4.5)
	# porch: deck, steps, posts, roof, rail, a chair
	var deck := k.mat("planks", Color(0.55, 0.5, 0.42), Color(0.4, 0.36, 0.3), 0.7)
	k.blk(Vector3(hx0 + 0.6, 0, hz), Vector3(hx1 - 0.6, 0.45, -0.95), deck)
	k.blk(Vector3(door_x - 0.8, 0, -0.95), Vector3(door_x + 0.8, 0.22, -0.6), deck)
	for px_ in [hx0 + 0.65, 25.4, 28.0, hx1 - 0.85]:
		k.blk(Vector3(px_, 0.45, -1.15), Vector3(px_ + 0.18, 3.0, -0.97), white)
	k.blk(Vector3(hx0 + 0.4, 3.0, hz), Vector3(hx1 - 0.4, 3.15, -0.75), shingle)
	k.blk(Vector3(hx0 + 0.6, 2.9, -1.15), Vector3(hx1 - 0.6, 3.0, -0.97), white)
	for rx in [[hx0 + 0.8, 25.4], [28.2, hx1 - 0.85]]:
		k.blk(Vector3(rx[0], 1.2, -1.12), Vector3(rx[1], 1.28, -1.0), white)
		var bx: float = rx[0]
		while bx < rx[1]:
			k.blk(Vector3(bx, 0.45, -1.09), Vector3(bx + 0.05, 1.2, -1.03), white)
			bx += 0.22
	k.chair(29.8, -2.1, k.flat(Color(0.55, 0.42, 0.28), 0.8), -1.0)
	k.cyl(Vector3(24.2, 0.45, -2.2), 0.2, 0.4, k.flat(Color(0.5, 0.3, 0.2), 0.8))
	k.box(Vector3(24.2, 1.0, -2.2), Vector3(0.4, 0.3, 0.4), k.flat(Color(0.25, 0.4, 0.2), 0.9))
	k.rain3d(Vector3(16, 0, -2), Vector3(20, 4, 6), 1200, Color(0.75, 0.8, 0.85, 0.3))


# ------------------------------------------------------------------ the Flores ranch kitchen

func ranch_kitchen(k: Kit) -> void:
	k.tint = Color(0.98, 0.9, 0.8)
	k.env({"ambient": Color(0.5, 0.45, 0.38), "ambient_energy": 0.32, "haze": 0.018,
		"haze_color": Color(0.9, 0.8, 0.65), "fog": Color(0.15, 0.12, 0.1)})
	var depth := 3.2
	var h := 2.7
	var z := -depth
	var cab := k.mat("vplanks", Color(0.5, 0.34, 0.2), Color(0.38, 0.25, 0.14), 0.6)
	var white := k.flat(Color(0.86, 0.84, 0.78), 0.6)
	var chrome := k.flat(Color(0.7, 0.7, 0.72), 0.2, 0.9)
	_room(k, depth, h, k.mat("vplanks", Color(0.82, 0.76, 0.56), Color(0.72, 0.66, 0.48)),
		k.mat("tile", Color(0.7, 0.66, 0.55), Color(0.55, 0.32, 0.25), 0.4),
		k.mat("noise", Color(0.78, 0.74, 0.65), Color(0.68, 0.64, 0.56)))
	k.vignette = 0.55
	# screen door she comes in through
	k.blk(Vector3(-0.1, 0, z), Vector3(1.1, 2.2, z + 0.05), white)
	k.blk(Vector3(0.05, 0.1, z + 0.05), Vector3(0.95, 2.05, z + 0.06), k.glow(Color(0.5, 0.56, 0.6), 0.5, k.img("rain", Color(0.5, 0.56, 0.6), Color(0.7, 0.75, 0.78), 16)))
	for y in [0.1, 1.0, 2.0]:
		k.blk(Vector3(0.0, y, z + 0.06), Vector3(1.0, y + 0.07, z + 0.1), white)
	# cabinets, counter, sink under the window, stove, fridge
	k.blk(Vector3(1.6, 0, z), Vector3(7.6, 0.9, z + 0.62), cab)
	k.blk(Vector3(1.55, 0.9, z), Vector3(7.65, 0.95, z + 0.66), k.flat(Color(0.75, 0.72, 0.65), 0.35))
	for x in range(0, 6):
		k.blk(Vector3(1.7 + x, 0.1, z + 0.62), Vector3(2.55 + x, 0.8, z + 0.64), cab)
		k.box(Vector3(2.45 + x, 0.7, z + 0.66), Vector3(0.05, 0.05, 0.04), chrome, false)
	k.blk(Vector3(1.6, 1.6, z), Vector3(3.4, 2.4, z + 0.35), cab)
	k.blk(Vector3(6.0, 1.6, z), Vector3(7.6, 2.4, z + 0.35), cab)
	k.window(3.8, 5.6, 1.25, 2.3, z + 0.02, Color(0.45, 0.52, 0.58), white, true, 0.8)
	k.blk(Vector3(4.1, 0.85, z + 0.1), Vector3(5.3, 0.96, z + 0.5), chrome)
	k.cyl(Vector3(4.7, 0.95, z + 0.12), 0.02, 0.3, chrome)
	k.goods(3.9, 5.5, 2.3, z + 0.04, z + 0.1, [Color(0.3, 0.5, 0.3), Color(0.7, 0.4, 0.2), Color(0.85, 0.82, 0.7)], 0.18)
	k.blk(Vector3(7.8, 0, z + 0.05), Vector3(8.6, 0.92, z + 0.7), white)
	k.blk(Vector3(7.8, 0.92, z + 0.05), Vector3(8.6, 1.2, z + 0.12), white)
	for i in 4:
		k.cyl(Vector3(7.98 + (i % 2) * 0.42, 0.92, z + 0.25 + (i / 2) * 0.3), 0.09, 0.02, k.flat(Color(0.1, 0.1, 0.1), 0.6))
	k.blk(Vector3(8.9, 0, z + 0.05), Vector3(9.8, 1.85, z + 0.75), k.flat(Color(0.82, 0.8, 0.72), 0.35))
	k.blk(Vector3(9.65, 0.8, z + 0.75), Vector3(9.7, 1.5, z + 0.8), chrome)
	k.poster(9.35, 1.4, z + 0.76, 0.3, 0.25, Color(0.9, 0.85, 0.6), Color(0.6, 0.2, 0.2))
	# table with beers, chairs
	var oak := k.mat("planks", Color(0.55, 0.4, 0.25), Color(0.42, 0.3, 0.18), 0.55)
	k.table(4.6, 7.6, -1.9, -0.9, 0.76, oak, oak)
	for cx in [4.9, 7.3]:
		k.chair(cx, -2.15, oak, -1.0)
	for i in 5:
		var m := k.glow(Color(0.45, 0.28, 0.08), 0.3)
		m.roughness = 0.1
		k.cyl(Vector3(5.0 + i * 0.55, 0.76, -1.5 + (i % 2) * 0.25), 0.035, 0.24, m)
	k.blk(Vector3(5.6, 0.76, -1.7), Vector3(6.2, 0.79, -1.3), k.flat(Color(0.85, 0.82, 0.72)))
	# hat on a hook, calendar, a clock
	k.box(Vector3(11.0, 1.75, z + 0.06), Vector3(0.05, 0.05, 0.12), chrome)
	k.blk(Vector3(10.7, 1.55, z + 0.08), Vector3(11.3, 1.7, z + 0.45), k.flat(Color(0.42, 0.3, 0.18), 0.8))
	k.blk(Vector3(10.85, 1.7, z + 0.15), Vector3(11.15, 1.85, z + 0.38), k.flat(Color(0.42, 0.3, 0.18), 0.8))
	k.blk(Vector3(12.0, 1.2, z), Vector3(12.6, 2.0, z + 0.02), k.mat("noise", Color(0.9, 0.88, 0.8), Color(0.35, 0.4, 0.3), 0.8, 0.0, 8))
	k.cyl(Vector3(13.6, 1.8, z + 0.02), 0.22, 0.05, white)
	k.blk(Vector3(13.0, 0, z), Vector3(14.4, 2.15, z + 0.06), white)
	k.blk(Vector3(13.12, 0, z + 0.06), Vector3(14.28, 2.07, z + 0.07), k.glow(Color(0.8, 0.6, 0.4), 0.3))
	k.pendant(Vector3(6.1, 2.05, -1.4), h, Color(1.0, 0.78, 0.5), 1.8, 5.5, k.flat(Color(0.75, 0.7, 0.55), 0.5))
	k.omni(Vector3(4.7, 1.8, z + 0.6), Color(0.6, 0.66, 0.72), 0.6, 3.5)


# ------------------------------------------------------------------ outside the corner store (flashback)

func store_front(k: Kit) -> void:
	k.tint = Color(0.88, 0.92, 1.0)
	k.env({"bg": Color(0.05, 0.06, 0.1), "ambient": Color(0.3, 0.34, 0.45), "ambient_energy": 0.6,
		"haze": 0.02, "haze_color": Color(0.8, 0.82, 0.9), "fog": Color(0.05, 0.06, 0.09), "fog_density": 0.02})
	k.sun(Vector3(-40, 25, 0), Color(0.5, 0.58, 0.8), 0.25, false)
	k.blk(Vector3(-40, -0.3, -80), Vector3(60, 0, 14), k.mat("noise", Color(0.2, 0.2, 0.21), Color(0.13, 0.13, 0.14), 0.6))
	for j in 5:
		k.blk(Vector3(-1.0 + j * 3.4, 0, -2.6), Vector3(-0.9 + j * 3.4, 0.012, -0.3), k.flat(Color(0.75, 0.75, 0.65), 0.6), false)
	var zf := -3.4
	var block := k.mat("block", Color(0.58, 0.56, 0.5), Color(0.44, 0.43, 0.4))
	k.blk(Vector3(-3, 0, -12), Vector3(17, 3.6, zf), block)
	k.blk(Vector3(-3.1, 3.6, -12), Vector3(17.1, 4.2, zf + 0.3), k.flat(Color(0.7, 0.15, 0.12), 0.5))
	k.words("CORNER MART", Vector3(7, 3.9, zf + 0.32), Color(0.95, 0.92, 0.85), 22)
	k.blk(Vector3(-3, 0, zf), Vector3(17, 0.15, zf + 1.2), k.flat(Color(0.45, 0.45, 0.43), 0.8))
	# shop windows glowing, goods behind them, the door
	for wx in [0.0, 4.2, 10.2]:
		k.blk(Vector3(wx, 0.7, zf - 0.02), Vector3(wx + 3.4, 2.7, zf), k.glow(Color(0.85, 0.95, 0.88), 0.8))
		k.blk(Vector3(wx - 0.06, 0.64, zf), Vector3(wx + 3.46, 0.7, zf + 0.08), k.flat(Color(0.2, 0.2, 0.2), 0.4, 0.6))
		k.blk(Vector3(wx + 1.68, 0.7, zf), Vector3(wx + 1.72, 2.7, zf + 0.05), k.flat(Color(0.2, 0.2, 0.2), 0.4, 0.6))
	k.poster(1.0, 1.8, zf + 0.01, 0.6, 0.8, Color(0.9, 0.8, 0.2), Color(0.8, 0.1, 0.1))
	k.poster(11.8, 1.6, zf + 0.01, 0.9, 0.5, Color(0.2, 0.4, 0.8), Color(0.95, 0.95, 0.9))
	k.words("OPEN", Vector3(6.0, 2.3, zf + 0.02), Color(1.0, 0.3, 0.35), 16, 3.0, 0.8)
	k.blk(Vector3(7.8, 0, zf), Vector3(9.8, 2.5, zf + 0.06), k.flat(Color(0.2, 0.2, 0.2), 0.4, 0.6))
	k.blk(Vector3(7.95, 0.05, zf + 0.06), Vector3(9.65, 2.4, zf + 0.07), k.glow(Color(0.8, 0.92, 0.85), 0.6))
	k.omni(Vector3(7.0, 1.8, zf + 1.6), Color(0.85, 0.95, 0.9), 2.0, 7.0, true)
	# ice chest, newspaper box, pay phone
	k.blk(Vector3(1.0, 0.15, zf + 0.15), Vector3(2.8, 1.15, zf + 0.9), k.flat(Color(0.85, 0.88, 0.92), 0.4))
	k.words("ICE", Vector3(1.9, 0.75, zf + 0.91), Color(0.2, 0.4, 0.8), 14)
	k.blk(Vector3(3.2, 0.15, zf + 0.2), Vector3(3.7, 1.1, zf + 0.6), k.flat(Color(0.15, 0.3, 0.6), 0.4))
	k.blk(Vector3(14.0, 0.9, zf), Vector3(14.6, 1.9, zf + 0.25), k.flat(Color(0.5, 0.52, 0.55), 0.3, 0.7))
	# streetlight, parked car, trees across the road
	k.cyl(Vector3(15.5, 0, -1.6), 0.09, 6.0, k.flat(Color(0.3, 0.3, 0.32), 0.5, 0.7))
	k.blk(Vector3(14.9, 5.8, -1.8), Vector3(15.6, 5.95, -1.4), k.flat(Color(0.3, 0.3, 0.32), 0.5, 0.7))
	k.blk(Vector3(14.95, 5.75, -1.75), Vector3(15.4, 5.8, -1.45), k.glow(Color(1.0, 0.65, 0.3), 5.0))
	k.spot(Vector3(15.2, 5.7, -1.6), Vector3(13.5, 0, -0.5), Color(1.0, 0.62, 0.28), 5.0, 10.0, 40.0, true, 2.0)
	k.car(Vector3(12.3, 0, -1.6), Color(0.15, 0.15, 0.17), 4.6)
	for j in 20:
		k.tree(-10 + j * 2.2 + k.rng.randf(), -20 - k.rng.randf() * 8, 1.8 + k.rng.randf() * 0.6)
