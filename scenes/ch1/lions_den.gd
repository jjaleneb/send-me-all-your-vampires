extends "res://scenes/shared/story_stage.gd"
## Chapter 1: the Lion's Den, inside.

func _setup() -> void:
	build_set("lions_den")
	actor("Jesse", 210)
	actor("Jayden", 120)
	actor("Sasha", 150)
	actor("Aurora", 290, true)


func _play() -> void:
	await narrate("The Lion's Den is too loud and too warm, the way it always is on Thursdays.")
	await narrate("The two old guys who basically live at the end of the bar are arguing about the Ducks like their lives depend on it, and somebody keeps feeding the jukebox quarters for Fleetwood Mac.")
	await player_walk_to("Jayden", 250, "[A] [D]  get behind the bar")
	face("Jayden", true)
	await narrate("Jayden ends up behind the bar within twenty minutes, because Jesse is a fucking disaster with a tap and Jayden can't physically watch her pour another glass of pure foam.")
	await timing("[E]  pour a beer, not foam", 0.18)
	await hop("Jesse", 3)
	var up := create_tween()
	up.tween_property(actors["Sasha"], "position:y", float(ground_y) - 30.0, 0.3)
	await up.finished
	await narrate("Sasha is sitting on the counter, which she is absolutely not allowed to do, swinging her legs and stealing limes.")
	await hop("Jesse", 2)
	await narrate("Jesse is on her third retelling of the AV room story, and every time she tells it Jayden hits her head a little harder.")
	await sit("Aurora")
	await narrate("Aurora sits on the stool across from her, nursing a gin and tonic she's barely touched.")
	await hop("Aurora", 3)
	await narrate("She laughs at something Sasha says, head thrown back and hand over her mouth like she's embarrassed by how loud it is.")
	await narrate("Jayden is not watching her. She's definitely watching the TV above her head, which is playing a basketball game she doesn't care about.")
	await narrate("Then somebody puts another quarter in the jukebox, and the first few notes of I Want You come through the speakers.")
	await narrate("Jayden's hand stops on the tap.")
	face("Aurora", false)
	await narrate("She looks up, and Aurora is already looking at her. Her fingers are tangled together on the bar, twisting, the way they always do when she's nervous.")
	await narrate("Neither of them says anything. Neither of them look away.")
	await hold("[E]  look away", 2.5)
	face("Jayden", true)
	await narrate("It holds for what feels like forever. For once, Jayden is the one who breaks first.")
	await say("Jayden", "Gonna grab some air,")
	await narrate("she mumbles to nobody, and she's out the back door before the first chorus.")
	await explore("Jayden", [exit_spot(12, "go out the back door")])
	go("res://scenes/ch1/lot.tscn")
