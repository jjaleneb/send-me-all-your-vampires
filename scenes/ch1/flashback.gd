extends "res://scenes/shared/story_stage.gd"
## Chapter 1: the night of the fight (flashback), back downstairs to Cameron,
## then the corner store and its parking lot.
## New writing (not from the Chapter 1 text): the argument topics and the store look-around line.

func _setup() -> void:
	flashback_grade()
	build_set("party")
	actor("Damien", 250, true)
	actor("Jayden", 30)


func _play() -> void:
	await narrate("The night went like this:")
	await narrate("The party at Aurora's house starts around ten, and gets crowded and rowdy around twelve.")
	await player_walk_to("Jayden", 200, "[A] [D]  push through the party")
	await narrate("At some point, Jayden makes the awful mistake of being in the same room as Damien Foster for more than thirty seconds,")
	face("Damien", true)
	await hop("Damien", 3)
	await choose(["Tell him his car is ugly", "Tell him his dad's campaign signs are uglier", "Tell him to move"])
	await hop("Jayden", 3)
	await hop("Damien", 3)
	await narrate("and they start to drunkenly argue about some dumb shit that doesn't make sense to any onlookers or their friends.")
	await player_walk_to("Jayden", 436, "[A] [D]  go upstairs")
	await narrate("She doesn't really remember what it was about when she stumbles up to Aurora's room ten minutes later.")
	await new_set(func():
		build_set("bedroom")
		actor("Jayden", 52)
		actor("Aurora", 300, true)
	)
	await sit("Jayden")
	await narrate("Aurora's upset about something, tears threatening to leave her eyes.")
	await walk("Aurora", 80, 1.4)
	await sit("Aurora")
	await narrate("She sits on the bed next to Jayden, and where the space between them would usually be less than an inch, it's at least a mile now.")
	await say("Aurora", "Are you okay?")
	await say("Jayden", "'m fine")
	await narrate("Truthfully, Jayden is annoyed. Annoyed that Damien always starts shit with her when she just doesn't care. Annoyed that Aurora lets him do it.")
	await walk("Aurora", 70, 0.15)
	await walk("Aurora", 80, 0.2)
	await narrate("Annoyed that she now touches and pulls her hand away just as quickly, like she's afraid of getting burned.")
	await narrate("But maybe, Jayden is the one who is afraid, and that's why she's so annoyed right now.")
	await say("Jayden", "You don't need to comfort me, just go find your stupid fucking boyfriend and wipe his tears or some shit")
	face("Jayden", false)
	await narrate("She's glaring at Aurora now, brown eyes intense and jaw set. She never looks at her like that.")
	await sit("Aurora", false)
	await say("Aurora", "Seriously? I came up here because I was fucking worried about you, and he was being a dick")
	await say("Aurora", "It's not like I like when he talks to you like that, but..")
	await narrate("She trails off, not finding a way to say but he's basically my boyfriend without pissing Jayden off.")
	await narrate("This effectively sobers Jayden up a little, and she's unable to register and swallow the break in her voice before it comes out.")
	await sit("Jayden", false)
	await say("Jayden", "Then why are you with him?")
	await narrate("They both stare at each other in silence for a moment, before Jayden, because she's still drunk, stupidly continues.")
	await say("Jayden", "You don't even fucking want him Aurora, I fucking know you don't")
	await walk("Aurora", 120, 0.3)
	await narrate("She winces at how harshly it comes out. The hand that was reaching out to comfort Jayden is retracted quickly at that, and she notices that Aurora is crying now.")
	await narrate("Yeah, Jayden was never the one who was afraid. Though afraid of what, exactly, she was never really sure.")
	await narrate("So the rest of the night goes like this. They argue some more about Aurora's stupid boyfriend,")
	await narrate("one of them brings up the infamous gossip surrounding them lately that has notably not died down, and Aurora finally admits that she's uncomfortable by it.")
	await player_walk_to("Jayden", 436, "[A] [D]  leave")
	await narrate("Jayden, almost fully sobered up after that, feels so bad about it that she finds Cameron Wilkes, who she believes is the only person in this town with more than three brain cells,")

	# back downstairs
	await new_set(func():
		build_set("party")
		actor("Cameron", 120)
		actor("Damien", 330, true)
		actor("Jayden", 436, true)
	)
	await explore("Jayden", [
		spot(330, "avoid Damien", func():
			await walk("Jayden", actors["Jayden"].position.x - 30, 0.4)),
		exit_spot(120, "find Cameron", func():
			face("Cameron", false)
			await hop("Cameron", 3)),
	])
	await narrate("downstairs and begs him to take her home.")
	walk_async("Cameron", 10, 1.6)
	await walk("Jayden", 30, 1.6)

	await new_set(func():
		build_set("corner_store")
		actor("Damien", 330, true)
		actor("Jayden", 30)
	)
	await narrate("When the end of the summer before their junior year comes around, she runs into Damien at the corner store.")
	await explore("Jayden", [
		spot(90, "grab a drink from the cooler", func():
			await narrate("The cooler hums. She grabs the first thing her hand lands on."), true),
		exit_spot(300, "go pay", func():
			await walk("Damien", 312, 0.2)
			face("Jayden", false)
			await hop("Damien", 4)),
	])
	await narrate("They both say some things, it's all kind of a blur.")
	await new_set(func():
		build_set("store_front")
		actor("Jayden", 200)
		actor("Damien", 270, true)
	)
	await walk("Damien", 230, 0.3)
	await hop("Damien", 4)
	await walk("Jayden", 188, 0.15)
	await press("[E]  hit him")
	await walk("Jayden", 214, 0.12)
	await hop("Jayden", 3)
	await knock_down("Damien")
	await narrate("Not much later, Damien finds himself on his back in the parking lot, Jayden's knuckles bruised and bloody, skin burning with anger and something much, much deeper.")
	await narrate("She narrowly avoids any charges somehow, and never talks to Aurora again.")
	await narrate("Stupid fight my ass, she thinks. There was always something much deeper and devastating between them.")
	go("res://scenes/ch1/av_room.tscn")
