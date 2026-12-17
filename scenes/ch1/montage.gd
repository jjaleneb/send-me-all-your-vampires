extends "res://scenes/shared/story_stage.gd"
## Chapter 1: a few months pass. Short playable vignettes.
## New writing (not from the Chapter 1 text): the look-around lines and Jesse's two short lines.

func _setup() -> void:
	build_set("tavern")
	actor("Jayden", 120)


func _play() -> void:
	await narrate("She takes over The Tavern, Jason's car maintenance shop, thankful for the mechanic experience she picked up from him and some friends in Los Angeles.")
	await explore("Jayden", [
		spot(418, "grab the impact wrench", func():
			await narrate("Jason's old impact wrench. His initials are still scratched into the handle."), true),
		spot(30, "look outside", func():
			await narrate("Rain on the lot. A truck slows down out front, then keeps going.")),
		spot(310, "look at the sign", func():
			await narrate("THE TAVERN, in paint that was white once. She never had the heart to redo it.")),
		exit_spot(164, "put the wheel back on", func():
			for i in 3:
				await timing("[E]  tighten the lug nut (%d/3)" % (i + 1))
				await hop("Jayden", 2)),
	])
	await new_set(func():
		build_set("soccer")
		actor("Jayden", 80)
		actor("Mari", 260)
	)
	await narrate("She visits her friends at University of Oregon's campus a few times, and goes to a few of Mari's soccer games.")
	await walk("Mari", 400, 1.0)
	await hop("Mari", 10)
	await hop("Jayden", 4)
	face("Mari", true)
	await hop("Mari", 4)
	await new_set(func():
		build_set("av_room")
		actor("Jesse", 260)
		actor("Jayden", 60)
	)
	await narrate("She helps Jesse Palmer set up AV equipment for her stupid podcast,")
	await explore("Jayden", [
		spot(112, "plug in the mixer", func():
			await hop("Jayden", 2), true),
		spot(200, "set up the mic", func():
			await hop("Jayden", 2), true),
		exit_spot(260, "tell Jesse it's done", func():
			face("Jesse", true)
			await hop("Jesse", 6)
			await say("Jesse", "You're a saint, Jayde. A grumpy saint.")),
	])
	await new_set(func():
		build_set("lions_den")
		actor("Jayden", 240)
		actor("Jesse", 200)
	)
	await narrate("and sometimes helps her work the bar at the Lion's Den, a gay hole-in-the-wall bar just outside of campus.")
	for i in 2:
		await timing("[E]  pour a beer, not foam (%d/2)" % (i + 1), 0.18)
		await hop("Jesse", 3)
	await say("Jesse", "Show off.")
	await narrate("Slowly, it feels less like a ghost town and more like home again, before her brother died and before everything went to shit.")
	await narrate("That is, of course, until the shit waltz her way back into Jayden's life.")
	go("res://scenes/ch1/jesse_rory.tscn")
