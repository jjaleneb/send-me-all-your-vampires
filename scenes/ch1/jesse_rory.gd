extends "res://scenes/shared/story_stage.gd"
## Chapter 1: Jesse won't stop talking about Aurora.

const ART := "res://art/environment/ch1/"


func _setup() -> void:
	backdrop(ART + "av_room.png")
	actor("Jesse", 250, true)
	actor("Jayden", 140)


func _play() -> void:
	await narrate("Calling Aurora Matthews shit is not very nice. If you had asked fifteen year old Jayden, she probably would have called her gold or glitter.")
	await narrate("Almost as haunting as Tamarack, Aurora Matthews just could not leave her heart and brain alone.")
	await narrate("They had the same friends, even though she was busy making a better life at Cornell, she was bound to come up in conversation.")
	await narrate("Helping Jesse out, someone extremely close to Aurora and extremely annoying in general, was not helpful in this.")
	await say("Jesse", "Oh hey, check out what Rory sent me.")
	await say("Jesse", "Give me a sec, Rory called.")
	await narrate("Rory, Rory, Rory. And worst of all,")
	await say("Jesse", "You should just talk to her.")
	await narrate("See, Jayden wasn't opposed to talking to Aurora, she just figured she wasn't allowed to anymore.")
	await narrate("She was sure Jesse did this to piss her off, after all she definitely knew the real reason for The Divorce, what their friends referred to their big fight as.")
	await narrate("She would mind the joke a lot less if it didn't actually feel that way.")
	await say("Jayden", "We just had a stupid fight, there's nothing else to it.")
	await narrate("The bullshit reason they gave everyone.")
	await narrate("She still replays that fight in her head from time to time.")
	go("res://scenes/ch1/flashback.tscn")
