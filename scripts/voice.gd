extends Node
## Who says what. A line is spoken by a person in the room (you hear where they are, and see
## the sound round their head), or by the narrator (Mara, grown up, looking back).
##
## Recordings: audio/voice/<id>.mp3. A line without one is a subtitle alone. Drop a recording
## in with the right name and it is used; run tools/gen_mouths.mjs once so the mouth follows it.

const LINES := {
	"n_dark": ["narrator", "They say I was born in the dark. It never felt dark to me."],
	"n_clicked": ["narrator", "When I was four, I found out that if I clicked my tongue... the world clicked back."],
	"n_danny": ["narrator", "Danny was the first one who asked me to teach him. So when he invited me to stay the night, I said yes before he finished the question."],
	"n_rain": ["narrator", "I always loved the rain. In the rain, I don't have to click. It draws everything for me."],
	"n_table": ["narrator", "I didn't know what was wrong. I only knew that everyone at that table had stopped breathing."],
	"n_hums": ["narrator", "One shoe. One knock. As long as he hums... he doesn't know."],
	"n_jingle": ["narrator", "Something was jingling, downstairs. Where the washing machine ran."],
	"n_stopped": ["narrator", "The humming stopped."],
	"n_keys": ["narrator", "The keys. Now the front door."],
	"n_off": ["narrator", "He had turned the house off. So that he could hear me."],
	"n_saw": ["narrator", "People ask me what I saw that night. I didn't see anything. I heard it. I smelled it. I had it on my hands."],
	"n_road": ["narrator", "Ruth held my hand the whole way down the road. Neither of us let go until it was light."],
	"n_listen": ["narrator", "I still click when I walk into a room. And I always listen for what doesn't click back."],
	"r_tried": ["ruth", "Mom tried it once. She got as far as the front door."],
	"r_phone": ["ruth", "There's a phone in the hall. Call your mom. Tell her you're sick. Tell her to come now."],
	"n_tone": ["narrator", "There should have been a tone."],
	"n_cord": ["narrator", "I followed the cord with my hand."],
	"r_soaked": ["ruth", "Look at the two of you. You're soaked."],
	"d_ruth": ["danny", "That's Ruth. She's my sister. She's okay."],
	"r_finally": ["ruth", "So you're Mara. He hasn't talked about anything else all week."],
	"d_hum": ["danny", "Dad's in the bathroom, fixing the tap. Hear him? When he hums, it's a good day."],
	"r_comehere": ["ruth", "Come here. I want to show you something."],
	"r_moms": ["ruth", "They were our mom's. Go on. Run your hand along them. Pick one."],
	"r_thatone": ["ruth", "... That one's her."],
	"r_booth": ["ruth", "She sang it in a booth at the fair, for fifty cents. It's the only one there is."],
	"d_notallowed": ["danny", "Ruth. We're not allowed."],
	"r_onesong": ["ruth", "He's busy with the tap. One song."],
	"n_colour": ["narrator", "People ask me if I know what colours are. I do. They came out of a needle."],
	"r_dance": ["ruth", "She used to dance with us. Right here."],
	"f_famous": ["father", "There she is, the famous Mara."],
	"d_okay": ["danny", "... He's humming. So it's okay."],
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
	"f_canhear": ["father", "I hear everything in this house."],
	"f_foundyou": ["father", "Found you."],
	"f_chair": ["father", "That's my wife's chair you're sitting in. Don't worry. She won't be needing it."],
	"f_late": ["father", "It's late to be wandering."],
	"f_there": ["father", "There you are."],
	"f_pipes": ["father", "Must be the pipes."],
	"f_room": ["father", "Ruth."],
	"r_wake": ["ruth", "Mara. Wake up."],
	"r_tonight": ["ruth", "We're leaving, tonight. I'll get Danny. You find his keys and open the front door. If he stops humming... hide. And don't make a sound."],
	"r_slipped": ["ruth", "Sorry! It slipped."],
	"r_broom": ["ruth", "Mara, help me find the broom. Now."],
	"r_warn": ["ruth", "Listen to me. Don't ever be alone with him. Do you understand? Tonight, put the chair against your door."],
	"r_leave": ["ruth", "Leave her alone! You are not doing this to her!"],
	"r_knife": ["ruth", "Mara! The knife! On the counter!"],
	"r_over": ["ruth", "It's over. It's over. Give me your hand."],
}

signal speaking(who: String, id: String, on: bool) # someone starts or stops talking

var cinema: Node
var over := false        # you were caught: nobody says anything more
var _named := {}         # who has been named: over the first words of each of them stands who it is
var _narrator: AudioStreamPlayer
var _mouths := {}        # person -> AudioStreamPlayer3D
var _shapes := {}        # line -> how open the mouth is over time (audio/voice/mouths.json)


func _ready() -> void:
	_narrator = AudioStreamPlayer.new()
	_narrator.volume_db = 9.0
	_narrator.bus = &"Voices"
	add_child(_narrator)
	_shapes = JSON.parse_string(FileAccess.get_file_as_string("res://audio/voice/mouths.json"))


## Gives a person a mouth: what they say comes from there and shows there.
func add_mouth(who: String, player: AudioStreamPlayer3D) -> void:
	_mouths[who] = player
	player.bus = &"Voices"


static func stream_for(id: String) -> AudioStream:
	var path := "res://audio/voice/%s.mp3" % id
	return load(path) if ResourceLoader.exists(path) else null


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
		p.set_meta("mouth", _shape(id))
		p.play()
	if OS.has_feature("editor") and OS.get_cmdline_user_args().size() > 0:
		print("[%s] %s" % [who, text])
	speaking.emit(who, id, true)
	var parts: Array[String] = [""]
	for s in text.replace("... ", "...~").replace(". ", ".|").replace("? ", "?|").replace("! ", "!|").replace("...~", "... ").split("|"):
		if parts[-1] != "" and parts[-1].length() + s.length() > 74:
			parts.append("")
		parts[-1] = (parts[-1] + " " + s).strip_edges()
	for s in parts:
		var t := seconds * s.length() / maxf(text.length(), 1.0)
		if over:
			return
		if stream == null or cinema.Settings.now.subtitles: # (what nobody has recorded yet is always written)
			if who != "narrator" and int(_named.get(who, 0)) < 2:
				_named[who] = int(_named.get(who, 0)) + 1
				s = {"father": "DANNY'S FATHER"}.get(who, who.to_upper()) + "\n" + s
			cinema.subtitle(s, who, t + 0.45)
		await get_tree().create_timer(t, false).timeout
	speaking.emit(who, id, false)


## How open the mouth is while a line is said: one value (0..1) per 1/40 s.
func _shape(id: String) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for c in str(_shapes.get(id, "")).to_ascii_buffer():
		out.append((c - 48 if c < 58 else c - 87) / 35.0)
	return out


func quiet() -> void:
	_narrator.stop()
	for m in _mouths.values():
		m.stop()
