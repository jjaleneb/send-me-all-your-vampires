extends "res://scenes/shared/story_stage.gd"
## Chapter 1: the Flores ranch, then a drink inside. Lines from the Chapter 1 text.
## New writing (not from the Chapter 1 text): every spot line, the second choice option, and Mike and Syd's kitchen lines. Edit freely.

const ART := "res://art/environment/ranch/"
const DOOR_X := 960.0

var car: Node3D
var hay: Sprite2D
var _mike_working := true


func _setup() -> void:
	car = build_set("ranch")["car"]
	actor("Mike", 470)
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


## Mike hauls hay into the stables and back while she walks up.
func _mike_loop() -> void:
	while _mike_working:
		await walk("Mike", 545, 1.1)
		if not _mike_working:
			break
		show_actor("Mike", false)
		await wait(0.6)
		show_actor("Mike")
		await walk("Mike", 470, 1.1)


func _play() -> void:
	await narrate("Michael Flores has been her best friend since they were eleven. Completely inseparable until Jayden left him in an attempt to run away from her past.")
	await narrate("He visited her in California sometimes, but she often had some excuse. If anyone understood her it was him, so he tried not to push.")
	await narrate("He still works on the ranch thankfully, and is the first to spot her as she walks up the driveway.")
	_mike_loop()
	await player_walk_to("Jayden", 420, "[A] [D]  walk up the driveway")
	_mike_working = false
	await wait(0.4)
	show_actor("Mike")
	await walk("Mike", 500, 0.4)
	face("Mike", false)
	await narrate("He's carrying some hay bales into the stables when he notices her footsteps approach him and throws a murmured we're closed over his shoulder.")
	await say("Mike", "We're closed.")
	await narrate("She can't help the smile that forms on her face.")
	var c := await choose(["You sure? Wanted to buy some eggs, I'll pay good money", "Not even for me?"])
	if c == 0:
		await say("Jayden", "You sure? Wanted to buy some eggs, I'll pay good money")
	else:
		await say("Jayden", "Not even for me?")
	GameState.change_relationship(&"mike", 1)
	# he swings around, drops the hay, and hugs her
	face("Mike", true)
	await wait(0.25)
	hay.reparent(view)
	create_tween().tween_property(hay, "position:y", ground_y - 7, 0.18)
	await walk("Mike", actors["Jayden"].position.x + 14, 0.35)
	hop("Jayden", 8)
	await hop("Mike", 8)
	await narrate("He swings around at the sound of her voice, doesn't give it a second thought before dropping the hay bales and lifting her up into a bone crushing hug.")
	hop("Jayden", 4)
	await hop("Mike", 4)
	await walk("Mike", actors["Jayden"].position.x + 26, 0.25)
	face("Mike", true)
	await narrate("He puts her down and stares at her for a second, as if to check if she's really there. She pretends not to notice the tears in his eyes.")
	await say("Mike", "Jayde, what the hell are y' doing here?")
	await say("Mike", "I mean y' know 'm happy to see y' but- I mean are y' alright?")
	await narrate("She thinks for a moment, studying her best friend.")
	await narrate("His hair is a little longer, like he hasn't cut it for a year or so, and he's got a few more freckles across his nose. He looks more tired than she had remembered.")
	c = await choose(["Well...", "Not really."])
	await say("Jayden", "Well..." if c == 0 else "Not really.")
	if c == 1:
		GameState.change_relationship(&"mike", 1)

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
	await walk("Mari", 745, 0.4)
	show_actor("Mari", false)
	var drive := create_tween()
	drive.tween_property(car, "position:x", -8.0, 3.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await narrate("Jayden tries to hide her laugh at Sydney's exasperated sigh as she walks towards the porch.")
	walk_async("Mike", DOOR_X - 110, 4.5)
	await player_walk_to("Jayden", DOOR_X - 60, "[A] [D]  walk to the porch")
	await say("Jayden", "I see you've found a replacement for me")
	await narrate("She says it with the most shit eating grin she can muster in her nervousness.")
	await narrate("Syd gives her a once over, unable to contain her toothy grin.")
	await say("Syd", "So one of my problem children leaves in a fit n' the other just shows up on my porch huh?")
	await walk("Syd", DOOR_X - 48, 0.3)
	await hop("Syd", 4)
	await say("Jayden", "Bad timing I guess")
	await walk("Syd", DOOR_X + 20, 0.6)
	await walk("Mike", DOOR_X + 20, 0.9)
	await player_walk_to("Jayden", DOOR_X + 10, "[A] [D]  go inside")
	await _kitchen()


func _kitchen() -> void:
	await new_set(func():
		build_set("ranch_kitchen")
		actor("Syd", 270, true)
		actor("Mike", 190)
		actor("Jayden", 40)
	)
	follow = actors["Jayden"]
	await explore("Jayden", [
		spot(150, "look out the window", func():
			await narrate("The rain's picked up. Mari's taillights are long gone down the road.")),
		spot(336, "open the fridge", func():
			await narrate("Syd's fridge is still mostly beer and eggs. She grabs three of the first one.")),
		spot(395, "look at the hat on the wall", func():
			await narrate("Mike's old hat, still hanging on the same hook by the door. Nobody in this house ever throws anything out.")),
		spot(195, "talk to Mike", func():
			face("Jayden", actors["Jayden"].position.x > 190)
			await say("Mike", "Sit down, Jayde. 'm not lettin' y' leave 'til y' tell me what happened."), false, false),
		spot(270, "talk to Syd", func():
			face("Jayden", actors["Jayden"].position.x > 270)
			await say("Syd", "Don't look at me like that. Drink first, then the truth."), false, false),
		exit_spot(225, "sit down at the table", func():
			actors["Jayden"].position.x = 225
			await sit("Jayden")
			await walk("Syd", 252, 0.4)
			await sit("Syd")
			await sit("Mike")),
	])
	await narrate("After a drink or two, Jayden finally tells them why she's back home.")
	await narrate("One lengthy lecture later, Syd offers her the ranch to stay in until she's ready to see Jason, on the condition that she actually plans on seeing him.")
	await narrate("She only stays for a week, against her better judgement.")
	GameState.set_flag(&"ch1_ranch_done")
	go("res://scenes/ch1/jason_house.tscn")
