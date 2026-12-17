extends "res://scenes/shared/story_stage.gd"
## Chapter 1: back at Jason's house.

const ART := "res://art/environment/ch1/"


func _setup() -> void:
	backdrop(ART + "jason_house.png")
	actor("Jason", 330, true)
	actor("Jayden", 40)


func _play() -> void:
	await narrate("Returning to her uncle's house isn't as bad as she thought it was going to be.")
	await walk("Jayden", 260)
	await walk("Jason", 280, 0.3)
	await hop("Jason", 5)
	await narrate("He welcomes her with open arms, the blow softened because of course he reads UCLA's newspaper, so thankfully she doesn't have to explain the situation too much.")
	await say("Jason", "Happy you're home.")
	await narrate("The most shit he gives her is a slap on the wrist and a happy you're home.")
	await narrate("It takes her a few months to share the sentiment, but eventually she falls back into Tamarack like she never left.")
	go("res://scenes/ch1/montage.tscn")
