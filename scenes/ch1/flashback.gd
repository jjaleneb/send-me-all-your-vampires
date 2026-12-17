extends "res://scenes/shared/story_stage.gd"
## Chapter 1: the night of the fight (flashback), then the corner store.

const ART := "res://art/environment/ch1/"


func _setup() -> void:
	flashback_grade()
	backdrop(ART + "party.png")
	actor("Damien", 250, true)
	actor("Jayden", 200)


func _play() -> void:
	await narrate("The night went like this:")
	await narrate("The party at Aurora's house starts around ten, and gets crowded and rowdy around twelve.")
	await narrate("At some point, Jayden makes the awful mistake of being in the same room as Damien Foster for more than thirty seconds,")
	await hop("Damien", 3)
	await hop("Jayden", 3)
	await narrate("and they start to drunkenly argue about some dumb shit that doesn't make sense to any onlookers or their friends.")
	await walk("Jayden", 420)
	await narrate("She doesn't really remember what it was about when she stumbles up to Aurora's room ten minutes later.")
	await new_set(func():
		backdrop(ART + "bedroom.png")
		actor("Jayden", 110)
		actor("Aurora", 136, true)
	)
	await narrate("Aurora's upset about something, tears threatening to leave her eyes.")
	await narrate("She sits on the bed next to Jayden, and where the space between them would usually be less than an inch, it's at least a mile now.")
	await say("Aurora", "Are you okay?")
	await say("Jayden", "'m fine")
	await narrate("Truthfully, Jayden is annoyed. Annoyed that Damien always starts shit with her when she just doesn't care. Annoyed that Aurora lets him do it.")
	await narrate("Annoyed that she now touches and pulls her hand away just as quickly, like she's afraid of getting burned.")
	await narrate("But maybe, Jayden is the one who is afraid, and that's why she's so annoyed right now.")
	await say("Jayden", "You don't need to comfort me, just go find your stupid fucking boyfriend and wipe his tears or some shit")
	await narrate("She's glaring at Aurora now, brown eyes intense and jaw set. She never looks at her like that.")
	await say("Aurora", "Seriously? I came up here because I was fucking worried about you, and he was being a dick")
	await say("Aurora", "It's not like I like when he talks to you like that, but..")
	await narrate("She trails off, not finding a way to say but he's basically my boyfriend without pissing Jayden off.")
	await narrate("This effectively sobers Jayden up a little, and she's unable to register and swallow the break in her voice before it comes out.")
	await say("Jayden", "Then why are you with him?")
	await narrate("They both stare at each other in silence for a moment, before Jayden, because she's still drunk, stupidly continues.")
	await say("Jayden", "You don't even fucking want him Aurora, I fucking know you don't")
	await narrate("She winces at how harshly it comes out. The hand that was reaching out to comfort Jayden is retracted quickly at that, and she notices that Aurora is crying now.")
	await narrate("Yeah, Jayden was never the one who was afraid. Though afraid of what, exactly, she was never really sure.")
	await narrate("So the rest of the night goes like this. They argue some more about Aurora's stupid boyfriend,")
	await narrate("one of them brings up the infamous gossip surrounding them lately that has notably not died down, and Aurora finally admits that she's uncomfortable by it.")
	await narrate("Jayden, almost fully sobered up after that, feels so bad about it that she finds Cameron Wilkes, who she believes is the only person in this town with more than three brain cells,")
	await narrate("downstairs and begs him to take her home.")
	await new_set(func():
		backdrop(ART + "corner_store.png")
		actor("Damien", 300, true)
		actor("Jayden", 180)
	)
	await narrate("When the end of the summer before their junior year comes around, she runs into Damien at the corner store.")
	await narrate("They both say some things, it's all kind of a blur.")
	await walk("Jayden", 280, 0.4)
	await press("[E]")
	await hop("Jayden", 3)
	await knock_down("Damien")
	await narrate("Not much later, Damien finds himself on his back in the parking lot, Jayden's knuckles bruised and bloody, skin burning with anger and something much, much deeper.")
	await narrate("She narrowly avoids any charges somehow, and never talks to Aurora again.")
	await narrate("Stupid fight my ass, she thinks. There was always something much deeper and devastating between them.")
	go("res://scenes/ch1/av_room.tscn")
