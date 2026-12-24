extends Node
## Who says what. A line is spoken by a person in the room (you hear where they are, and see
## the sound round their head), or by the narrator (Mara, grown up, looking back).
##
## Recordings: audio/voice/<id>.mp3. A line without one uses audio/voice/temp/<id>.wav (a
## rough computer voice, to be replaced); without that, the subtitle alone. Drop a recording
## in with the right name and it is used, nothing else to change.

const LINES := {
	"n_dark": ["narrator", "They say I was born in the dark. It never felt dark to me."],
	"n_clicked": ["narrator", "When I was four, I found out that if I clicked my tongue... the world clicked back."],
	"n_danny": ["narrator", "Danny was the first one who asked me to teach him. So when he invited me to stay the night, I said yes before he finished the question."],
	"n_table": ["narrator", "I didn't know what was wrong. I only knew that everyone at that table had stopped breathing."],
	"n_hums": ["narrator", "One shoe. One knock. As long as he hums... he doesn't know."],
	"n_jingle": ["narrator", "Something was jingling, downstairs. Where the washing machine ran."],
	"n_stopped": ["narrator", "The humming stopped."],
	"n_keys": ["narrator", "The keys. Now the front door."],
	"n_saw": ["narrator", "People ask me what I saw that night. I didn't see anything. I heard it. I smelled it. I had it on my hands."],
	"n_road": ["narrator", "Ruth held my hand the whole way down the road. Neither of us let go until it was light."],
	"n_listen": ["narrator", "I still click when I walk into a room. And I always listen for what doesn't click back."],
	"d_came": ["danny", "You came! Dad, she's here!"],
	"d_thing": ["danny", "Do the thing. The clicking thing. Can you tell where I am?"],
	"d_hide": ["danny", "That is so cool. Okay, hide and seek! You hide, I'll count. There's a big wardrobe by the wall. Nobody ever finds me in there."],
	"d_count": ["danny", "One... two... three... four... five..."],
	"d_mom": ["danny", "Mom doesn't live with us anymore."],
	"f_mara": ["father", "Mara?"],
	"f_welcome": ["father", "There she is, the famous Mara. Come in, come in. Mind the step."],
	"f_leg": ["father", "Don't let the leg frighten you. Lost the real one years ago. And my eyes are nearly as bad as yours, so we'll get along fine."],
	"f_found": ["father", "Found you. ... Supper's ready."],
	"f_eat": ["father", "Eat up. Nobody leaves this table hungry."],
	"f_hear": ["father", "When your eyes go, you learn to listen. I hear everything in this house. Every door. Every step. But you'd know all about that."],
	"f_come": ["father", "Mara. Come over here a minute."],
	"f_plate": ["father", "Ruth. Look what you've done."],
	"f_canhear": ["father", "I can hear you, Mara."],
	"f_late": ["father", "It's late to be wandering."],
	"f_there": ["father", "There you are."],
	"f_pipes": ["father", "Must be the pipes."],
	"f_room": ["father", "Get back in your room, Ruth!"],
	"r_wake": ["ruth", "Mara. Wake up. We're leaving, tonight. I'll get Danny. You find his keys and open the front door. If he stops humming... hide. And don't make a sound."],
	"r_sorry": ["ruth", "Sorry! It slipped. Mara, help me find the broom. Now."],
	"r_warn": ["ruth", "Listen to me. Don't ever be alone with him. Do you understand? Tonight, put the chair against your door."],
	"r_leave": ["ruth", "Leave her alone! You are not doing this to her!"],
	"r_knife": ["ruth", "Mara! The knife! On the counter!"],
	"r_over": ["ruth", "It's over. It's over. Give me your hand."],
}

var cinema: Node
var over := false        # you were caught: nobody says anything more
var _narrator: AudioStreamPlayer
var _mouths := {}        # person -> AudioStreamPlayer3D


func _ready() -> void:
	_narrator = AudioStreamPlayer.new()
	_narrator.volume_db = 9.0
	add_child(_narrator)


## Gives a person a mouth: what they say comes from there and shows there.
func add_mouth(who: String, player: AudioStreamPlayer3D) -> void:
	_mouths[who] = player


static func stream_for(id: String) -> AudioStream:
	for p in ["res://audio/voice/%s.mp3" % id, "res://audio/voice/temp/%s.wav" % id]:
		if ResourceLoader.exists(p):
			return load(p)
	return null


## Says a line; await it to go on when it is finished. Long lines show a sentence or two at a time.
func say(id: String) -> void:
	if over:
		return
	var who: String = LINES[id][0]
	var text: String = LINES[id][1]
	var stream := stream_for(id)
	var seconds := 1.0 + text.length() * 0.058
	if stream:
		seconds = stream.get_length()
		var p = _mouths.get(who, _narrator)
		p.stream = stream
		p.play()
	if OS.has_feature("editor") and OS.get_cmdline_user_args().size() > 0:
		print("[%s] %s" % [who, text])
	var parts: Array[String] = [""]
	for s in text.replace("... ", "...~").replace(". ", ".|").replace("? ", "?|").replace("! ", "!|").replace("...~", "... ").split("|"):
		if parts[-1] != "" and parts[-1].length() + s.length() > 74:
			parts.append("")
		parts[-1] = (parts[-1] + " " + s).strip_edges()
	for s in parts:
		var t := seconds * s.length() / maxf(text.length(), 1.0)
		if over:
			return
		cinema.subtitle(s, who, t + 0.45)
		await get_tree().create_timer(t).timeout


func quiet() -> void:
	_narrator.stop()
	for m in _mouths.values():
		m.stop()
