extends "res://scenes/shared/story_stage.gd"
## Chapter 1: a few months pass. Short playable vignettes.

const ART := "res://art/environment/ch1/"


func _setup() -> void:
	_tavern()


func _tavern() -> void:
	backdrop(ART + "tavern.png")
	actor("Jayden", 180)
	rain(160, 0.3)


func _play() -> void:
	await narrate("She takes over The Tavern, Jason's car maintenance shop, thankful for the mechanic experience she picked up from him and some friends in Los Angeles.")
	for i in 3:
		await press("[E]  tighten the lug nut (%d/3)" % (i + 1))
		await hop("Jayden", 2)
	await new_set(func():
		backdrop(ART + "soccer.png")
		actor("Jayden", 80)
		actor("Mari", 330)
	)
	await narrate("She visits her friends at University of Oregon's campus a few times, and goes to a few of Mari's soccer games.")
	await walk("Mari", 400, 1.0)
	await hop("Mari", 10)
	await hop("Jayden", 4)
	await new_set(func():
		backdrop(ART + "av_room.png")
		actor("Jesse", 260)
		actor("Jayden", 130)
	)
	await narrate("She helps Jesse Palmer set up AV equipment for her stupid podcast,")
	await new_set(func():
		backdrop(ART + "lions_den.png")
		actor("Jayden", 240)
		actor("Jesse", 200)
	)
	await narrate("and sometimes helps her work the bar at the Lion's Den, a gay hole-in-the-wall bar just outside of campus.")
	await narrate("Slowly, it feels less like a ghost town and more like home again, before her brother died and before everything went to shit.")
	await narrate("That is, of course, until the shit waltz her way back into Jayden's life.")
	go("res://scenes/ch1/jesse_rory.tscn")
