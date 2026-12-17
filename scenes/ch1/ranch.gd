extends "res://scenes/shared/story_stage.gd"
## Chapter 1: the Flores ranch. Lines from the Chapter 1 text.

const ART := "res://art/environment/ranch/"
const DOOR_X := 960.0

var car: Sprite2D
var hay: Sprite2D


func _setup() -> void:
	backdrop(ART + "sky.png", 0.05, 480)
	backdrop(ART + "hills.png", 0.35)
	backdrop(ART + "treeline.png", 0.7)
	backdrop(ART + "ranch.png")
	world_w = 1280
	car = prop(ART + "car.png", Vector2(640, ground_y - 33))
	actor("Mike", 500)
	hay = Sprite2D.new()
	hay.texture = tex(ART + "hay_bale.png")
	hay.position = Vector2(8, -30)
	actors["Mike"].add_child(hay)
	actor("Syd", DOOR_X, true)
	actor("Mari", DOOR_X - 14)
	show_actor("Syd", false)
	show_actor("Mari", false)
	actor("Jayden", 40)
	rain(200, 0.35)


func _play() -> void:
	await narrate("Michael Flores has been her best friend since they were eleven. Completely inseparable until Jayden left him in an attempt to run away from her past.")
	await narrate("He visited her in California sometimes, but she often had some excuse. If anyone understood her it was him, so he tried not to push.")
	await narrate("He still works on the ranch thankfully, and is the first to spot her as she walks up the driveway.")
	await player_walk_to("Jayden", 420)
	await narrate("He's carrying some hay bales into the stables when he notices her footsteps approach him and throws a murmured we're closed over his shoulder.")
	await say("Mike", "We're closed.")
	await narrate("She can't help the smile that forms on her face.")
	await say("Jayden", "You sure? Wanted to buy some eggs, I'll pay good money")
	# he swings around, drops the hay, and hugs her
	face("Mike", true)
	await wait(0.25)
	hay.reparent(view)
	create_tween().tween_property(hay, "position:y", ground_y - 7, 0.18)
	await walk("Mike", actors["Jayden"].position.x + 14, 0.35)
	hop("Jayden", 8)
	await hop("Mike", 8)
	await narrate("He swings around at the sound of her voice, doesn't give it a second thought before dropping the hay bales and lifting her up into a bone crushing hug.")
	await walk("Mike", actors["Jayden"].position.x + 26, 0.25)
	face("Mike", true)
	await narrate("He puts her down and stares at her for a second, as if to check if she's really there. She pretends not to notice the tears in his eyes.")
	await say("Mike", "Jayde, what the hell are y' doing here?")
	await say("Mike", "I mean y' know 'm happy to see y' but- I mean are y' alright?")
	await narrate("She thinks for a moment, studying her best friend.")
	await narrate("His hair is a little longer, like he hasn't cut it for a year or so, and he's got a few more freckles across his nose. He looks more tired than she had remembered.")
	await say("Jayden", "Well...")

	# the front door gets thrown open
	pan_to(760)
	show_actor("Syd")
	show_actor("Mari")
	await say("Syd", "Mari y' get back here right now!")
	await narrate("Sydney Watkins still looks the same, and still sounds like she smokes three packs a day.")
	var to_car := walk_async("Mari", 720, 2.0)
	await wait(0.8)
	face("Mike", false)
	await say("Mike", "Where y' goin' Mar?")
	if to_car.is_running():
		await to_car.finished
	face("Mari", true)
	await narrate("She snaps her head around, probably to spew some not very nice things at him, but is visibly shocked to see Jayden next to him.")
	await hop("Jayden", 3)
	await narrate("She points and starts to say something as Jayden offers an amused wave, but just huffs and speed walks to her car.")
	show_actor("Mari", false)
	var drive := create_tween()
	drive.tween_property(car, "position:x", -140.0, 3.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await narrate("Jayden tries to hide her laugh at Sydney's exasperated sigh as she walks towards the porch.")
	follow = actors["Jayden"]
	await walk("Jayden", DOOR_X - 60)
	await say("Jayden", "I see you've found a replacement for me")
	await narrate("She says it with the most shit eating grin she can muster in her nervousness.")
	await narrate("Syd gives her a once over, unable to contain her toothy grin.")
	await say("Syd", "So one of my problem children leaves in a fit n' the other just shows up on my porch huh?")
	await walk("Syd", DOOR_X - 48, 0.3)
	await hop("Syd", 4)
	await say("Jayden", "Bad timing I guess")
	await narrate("After a drink or two, Jayden finally tells them why she's back home.")
	await narrate("One lengthy lecture later, Syd offers her the ranch to stay in until she's ready to see Jason, on the condition that she actually plans on seeing him.")
	await narrate("She only stays for a week, against her better judgement.")
	GameState.set_flag(&"ch1_ranch_done")
	go("res://scenes/ch1/jason_house.tscn")
