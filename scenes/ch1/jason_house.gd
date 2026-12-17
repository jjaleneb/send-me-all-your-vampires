extends "res://scenes/shared/story_stage.gd"
## Chapter 1: back at Jason's house.
## New writing (not from the Chapter 1 text): the look-around lines and the reply choices.

func _setup() -> void:
	build_set("jason_house")
	actor("Jason", 330, true)
	actor("Jayden", 28)


func _play() -> void:
	await narrate("Returning to her uncle's house isn't as bad as she thought it was going to be.")
	await explore("Jayden", [
		spot(115, "look out the window", func():
			await narrate("Same view. Same rain. Same crooked mailbox he's been promising to fix since she was nine.")),
		spot(220, "look at the photos", func():
			await narrate("Three frames over the couch. She doesn't let herself look at the middle one for very long.")),
		spot(293, "turn on the lamp", func():
			await narrate("The bulb flickers twice before it catches. Some things in this house never get fixed.")),
		spot(357, "look at the bookshelf", func():
			await narrate("His books are still alphabetized. The bottles tucked behind them are not.")),
		spot(436, "look into the kitchen", func():
			await narrate("The kitchen smells like coffee and something burnt. Two mugs in the sink. He was expecting her.")),
		exit_spot(330, "talk to Jason", _welcome),
	])
	await narrate("It takes her a few months to share the sentiment, but eventually she falls back into Tamarack like she never left.")
	go("res://scenes/ch1/montage.tscn")


func _welcome() -> void:
	face("Jason", actors["Jayden"].position.x < 330)
	await walk("Jason", actors["Jayden"].position.x + (22 if actors["Jayden"].position.x < 330 else -22), 0.4)
	await hop("Jason", 5)
	await narrate("He welcomes her with open arms, the blow softened because of course he reads UCLA's newspaper, so thankfully she doesn't have to explain the situation too much.")
	await say("Jason", "Happy you're home.")
	await narrate("The most shit he gives her is a slap on the wrist and a happy you're home.")
	var c := await choose(["...Yeah.", "Don't get used to it.", "[let him hug you]"])
	match c:
		0:
			await say("Jayden", "...Yeah.")
			GameState.change_relationship(&"jason", 1)
		1:
			await say("Jayden", "Don't get used to it.")
		2:
			hop("Jayden", 3)
			await hop("Jason", 3)
			GameState.change_relationship(&"jason", 2)
