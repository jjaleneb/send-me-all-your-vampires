extends "res://scenes/shared/story_stage.gd"
## Chapter 1: the AV room. Aurora walks back in.

const ART := "res://art/environment/ch1/"


func _setup() -> void:
	backdrop(ART + "av_room.png")
	actor("Jesse", 300, true)
	actor("Sasha", 340, true)
	actor("Aurora", 425, true)
	show_actor("Aurora", false)
	actor("Jayden", 130)
	actors["Jayden"].position.y = ground_y + 20   # under the table


func _play() -> void:
	await narrate("So she ignores Jesse's stupid attempts at setting them back up again, until she absolutely can't.")
	await narrate("She's working on the equipment in the AV room, Jesse kicked too hard under the table again and fucked something up.")
	for i in 3:
		await press("[E]  reconnect a cable (%d/3)" % (i + 1))
	await narrate("She's forced to listen to her loud and disgustingly flirty conversation with Sasha Lambert, one of Jayden's best friends.")
	await say("Jayden", "If you guys are gonna jump each other's bones right now, can you take it outside of this room?")
	await say("Sasha", "You don't wanna join?")
	await narrate("Sasha says it in a faux sweet voice, and Jayden guesses she's batting her eyelashes to go with it.")
	await narrate("Just as she's about to fire some insult back she hears the door swing open.")
	show_actor("Aurora")
	await walk("Sasha", 400, 0.4)
	await narrate("Sasha actually squeals and runs to the door.")
	await say("Sasha", "There you are! We told you to be here thirty minutes ago")
	await say("Jesse", "imsorrypleasedontkillme")
	await narrate("Jesse pats her on the back and mumbles it very fast.")
	await say("Aurora", "Um...I sort of got lost?")
	await narrate("Jayden jumps at the voice and hits her head under the table,")
	await say("Jayden", "Ow, fuck")
	var up := create_tween()
	up.tween_property(actors["Jayden"], "position:y", float(ground_y), 0.4)
	await up.finished
	await narrate("What the fuck? Jayden would recognize that voice anywhere. What the fuck, Jesse.")
	await narrate("She decides the floor probably isn't the best place for her to be and stands up.")
	await narrate("Of course Aurora is looking at her. She's actively in conversation with Sasha and Jesse, but she can't seem to take her eyes off her.")
	await say("Aurora", "Jayden?")
	await narrate("Jayden feels her face heat up a little and is immediately pissed off at it. She clears her throat, rubbing the spot on the back of her head.")
	await say("Jayden", "Hey...Aurora")
	await walk("Aurora", 170, 1.6)
	await narrate("To her surprise, she beams and walks over to her, stepping into her personal space a little.")
	await walk("Jayden", 112, 0.25)
	face("Jayden", false)
	await narrate("On instinct, Jayden steps back. She tries to ignore how Aurora winces, almost as if she surprised herself.")
	await say("Aurora", "What are you doing here?")
	await narrate("She looks a little different. Her bangs are longer, and her hair is curlier. Jayden remembers all of the times she told her she was gonna fry it off by straightening it everyday.")
	await narrate("She's got more freckles too, and her eyes are a little deeper blue.")
	await narrate("Before she can embarrass herself any more by studying her face, she reminds herself to speak.")
	await say("Jayden", "Moved back")
	await narrate("is all she can manage unfortunately, she was never too articulate in the presence of Aurora Matthews.")
	await narrate("She looks confused and almost sad for a second, before Jesse interrupts and announces they're all grabbing something to eat,")
	await say("Jesse", "We're all grabbing something to eat. Together.")
	await narrate("aiming a very enunciated together at Jayden.")
	await narrate("She was surely going to catch a murder charge very soon.")
	go("res://scenes/ch1/diner.tscn")
