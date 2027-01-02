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
	"n_starts": ["narrator", "But it doesn't start in this room. It starts with a bell."],
	"t_notblind": ["teacher", "Blind as a bat, people say. A bat isn't blind. It shouts, and then it listens to what comes back."],
	"b_likemara": ["ben", "Like Mara!"],
	"t_exactly": ["teacher", "Exactly like Mara."],
	"b_doit": ["ben", "Do it, Mara! Do it!"],
	"all_whoa": ["all", "Whoa."],
	"n_doit": ["narrator", "Somebody always says, do it. I always do it."],
	"d_note": ["danny", "It's a note."],
	"m_note": ["mara", "I can feel that it's a note, Danny."],
	"d_oh": ["danny", "Oh. Right. Sorry."],
	"d_says": ["danny", "It says, who's got an orange. I can smell it and I'm STARVING."],
	"n_smells": ["narrator", "Smells have colours. Nobody ever believes me."],
	"n_coffee": ["narrator", "That was the teacher's coffee. It had been cold since the morning."],
	"n_gum": ["narrator", "And that was a gum. Strawberry. It had been under that desk since September."],
	"m_lily": ["mara", "Lily. Under her desk."],
	"d_psst": ["danny", "Psst! Lily! Halves?"],
	"l_shh": ["lily", "SHHH!"],
	"d_slice": ["danny", "Here. You smelled it first."],
	"n_taste": ["narrator", "A smell comes to you. A taste goes off inside you."],
	"d_ohno": ["danny", "Oh no. ... Oh, NO."],
	"n_fart": ["narrator", "I was the only one in that room who knew for sure."],
	"d_who": ["danny", "Who WAS that? Mara. You know. You always know."],
	"b_notme": ["ben", "What? No! It wasn't ME!"],
	"l_notme": ["lily", "Excuse me?"],
	"s_notme": ["sam", "I didn't even have lunch!"],
	"d_notme": ["danny", "Mara. I'm the one who ASKED you."],
	"t_notme": ["teacher", "I beg your pardon?"],
	"m_tom": ["mara", "Tom."],
	"tm_chair": ["tom", "It was the CHAIR!"],
	"tm_chair2": ["tom", "That was the chair, too."],
	"n_palm": ["narrator", "He never gave me a note again. He wrote into my hand after that. With one finger, one letter at a time."],
	"t_window": ["teacher", "I am going to open a window."],
	"n_warn": ["narrator", "I could see it drifting towards Ben. I could have warned him."],
	"b_ew": ["ben", "EWWW! TOM!"],
	"n_tell": ["narrator", "Of everything that happened that Friday, that's the part I like to tell."],
	"t_monday": ["teacher", "Chapter nine! For MONDAY!"],
	"n_steps": ["narrator", "Everybody's steps looked the same to me. White, and in a hurry."],
	"n_except": ["narrator", "Except his. I don't know if my blue is your blue. But Danny's steps were blue."],
	"v_principal": ["voice", "Miss Mara. This is the principal speaking."],
	"l_nope": ["lily", "Nope!"],
	"s_nope": ["sam", "Wrong!"],
	"m_know": ["mara", "I know your steps, Danny."],
	"l_again": ["lily", "She got you AGAIN!"],
	"d_toes": ["danny", "I was on my TOES!"],
	"m_blue": ["mara", "Blue toes."],
	"d_hop": ["danny", "What if I hop?"],
	"m_silly": ["mara", "Blue. And silly."],
	"d_limp": ["danny", "What if I limp?"],
	"m_limp": ["mara", "Then you're you, limping."],
	"n_limp": ["narrator", "He did it very well. Then he stopped laughing. I didn't know why yet."],
	"tm_fetch": ["tom", "Hey, Danny! FETCH!"],
	"d_giveit": ["danny", "Hey! Give it BACK!"],
	"n_loud": ["narrator", "A loud place is a bright place. At ten past three on a Friday, there was nowhere brighter than school."],
	"n_home": ["narrator", "Then everybody went home, and took the light with them."],
	"d_here": ["danny", "Mara? I'm over here."],
	"d_bag": ["danny", "They threw my bag in there. In the storeroom."],
	"d_light": ["danny", "The bulb's dead. I can't see anything in there."],
	"n_wolf": ["narrator", "He said it the way you'd say there was a wolf in there."],
	"d_somebody": ["danny", "Is... is somebody in there?"],
	"n_breathe": ["narrator", "People breathe. This one didn't. It was the drama club's dummy, in a wig."],
	"n_apple": ["narrator", "There was an apple in it. A whole one. They don't smell of anything until somebody bites them. ... Danny was a bit like that."],
	"k_dark": ["kid", "Let's see how she likes it in the dark!"],
	"d_hey": ["danny", "Hey! That's not funny! Mara, don't move! I'll get the key!"],
	"n_frighten": ["narrator", "It took me a while to understand that it was supposed to frighten me."],
	"d_key": ["danny", "Mara? It's me! I've got the key! Knock if you're okay!"],
	"d_fell": ["danny", "It's nothing. I fell. Off the swing."],
	"d_scared": ["danny", "You weren't even scared."],
	"d_listen": ["danny", "I was listening, before. You walked all the way to the back. You didn't bump into anything. Not once."],
	"d_anyhouse": ["danny", "Could you do that in any house?"],
	"n_compliment": ["narrator", "I thought it was a compliment."],
	"d_code": ["danny", "Me and my sister have a thing. With knocks. Do you want to learn it?"],
	"d_one": ["danny", "One. He's coming."],
	"d_two": ["danny", "Two. All clear."],
	"d_three": ["danny", "Three. Hide."],
	"d_younow": ["danny", "Now you. Do all clear."],
	"d_andhide": ["danny", "Yes! And now hide."],
	"d_good": ["danny", "You're faster than me."],
	"n_who": ["narrator", "I should have asked him who 'he' was."],
	"d_over": ["danny", "Do you want to come over? Today? You could stay the night."],
	"d_nice": ["danny", "My dad's nice, when there's somebody there."],
	"d_five": ["danny", "Come at five! But don't ring the bell! I'll wait for you outside!"],
	"n_rain": ["narrator", "I always loved the rain. In the rain, I don't have to click. It draws everything for me."],
	"n_table": ["narrator", "I didn't know what was wrong. I only knew that everyone at that table had stopped breathing."],
	"n_hums": ["narrator", "One shoe. One knock. As long as he hums... he doesn't know."],
	"n_jingle": ["narrator", "Something was jingling, downstairs. Where the washing machine ran."],
	"n_stopped": ["narrator", "The humming stopped."],
	"n_keys": ["narrator", "The keys. Now the front door."],
	"n_myshoes": ["narrator", "Mine. He had polished them."],
	"n_marks": ["narrator", "Notches, in the door frame. One for every birthday. Somebody had stopped cutting them."],
	"n_collar": ["narrator", "A dog's collar. The buckle was still closed."],
	"n_satchel": ["narrator", "Ruth's school bag. Her books were still in it."],
	"n_noshoes": ["narrator", "Not without my shoes. It was a long way, and it was raining."],
	"n_off": ["narrator", "He had turned the house off. So that he could hear me."],
	"n_slippers": ["narrator", "And then my dad came, in his slippers. I knew him by his steps."],
	"n_saw": ["narrator", "People ask me what I saw that night. I didn't see anything. I heard it. I smelled it. I had it on my hands."],
	"n_road": ["narrator", "Ruth held my hand the whole way down the road. Neither of us let go until it was light."],
	"n_listen": ["narrator", "I still click when I walk into a room. And I always listen for what doesn't click back."],
	"r_phone": ["ruth", "There's a phone in the hall. Call your dad. Tell him you're sick. Tell him to come now."],
	"n_firstring": ["narrator", "My dad picks up at the first ring. He always has."],
	"n_tone": ["narrator", "There should have been a tone."],
	"n_cord": ["narrator", "I followed the cord with my hand."],
	"d_bath": ["danny", "He's in the bath. When the water runs, he can't hear."],
	"r_eleven": ["ruth", "Eleven minutes."],
	"d_toast": ["danny", "She burned the toast. Every single time."],
	"r_toast": ["ruth", "She said that's how they eat it in Paris."],
	"d_voices": ["danny", "And she did all the voices. When she read to us."],
	"r_oranges": ["ruth", "She smelled of oranges."],
	"n_her": ["narrator", "I never met their mother. But I could tell you exactly what she looked like."],
	"d_louder": ["danny", "Louder! Mara, turn it up!"],
	"r_louder": ["ruth", "The water's still running. He won't hear. Go on, Mara, the big knob. All the way up."],
	"d_evenmore": ["danny", "More! More!"],
	"n_noclick": ["narrator", "I clicked, and the song took it."],
	"f_water": ["father", "You think I can't hear her through a little water?"],
	"f_only": ["father", "There's only the one."],
	# --- 2. what you do with them
	"d_puddle": ["danny", "There's a puddle here. The biggest one in the street. You have to jump in it. It's a rule."],
	"n_puddle": ["narrator", "A puddle is a click you make with your feet."],
	"d_again": ["danny", "Again! Both feet!"],
	"n_coat": ["narrator", "There was somebody standing in the doorway. I told myself it was a coat."],
	"n_coat2": ["narrator", "Then the coat closed the door."],
	"f_hand": ["father", "My hand's out, Mara. Right in front of you."],
	"f_rude": ["father", "It's rude, to leave a man standing with his hand out."],
	"n_nohand": ["narrator", "I found the man. I didn't find a hand."],
	"n_held": ["narrator", "I held mine out. I waited for somebody to take it."],
	"f_checking": ["father", "Huh. ... She really can't see a thing."],
	"n_pockets": ["narrator", "Both his hands were in his pockets. They had been there the whole time."],
	"f_sharp": ["father", "Sharp. ... I'll have to watch you."],
	# --- 5. the wood
	"f_wood": ["father", "Mara! You've got two arms. Come and help me with the wood. ... Please."],
	"n_please": ["narrator", "He said please."],
	"f_clear": ["father", "I can't see where you are. Click, when you're out of the way."],
	"f_clear2": ["father", "Clear?"],
	"f_notclear": ["father", "No, you're not. I can hear where that came from."],
	"f_planted": ["father", "My wife planted this one. The day we moved in. It never gave much."],
	"f_says": ["father", "What does Danny say about me? At school."],
	"f_nod": ["father", "I can't see you do that, Mara. You of all people."],
	"m_nice": ["mara", "He says you're nice."],
	"n_rest": ["narrator", "I left out the end of that sentence."],
	"f_hold": ["father", "Hold this a minute. Careful. It's sharp."],
	"n_back": ["narrator", "He turned his back on me. It was as wide as a door."],
	"f_heavy": ["father", "Heavy, isn't it."],
	"n_lifted": ["narrator", "I only wanted to know how heavy it was."],
	"n_minute": ["narrator", "I have thought about that minute more than about all the others."],
	"f_steady": ["father", "You don't shake. ... Danny shakes."],
	"f_side": ["father", "You take that side."],
	# --- 6. the fire
	"f_light": ["father", "Ruth. Make us a fire. Our guest is cold."],
	"f_on": ["father", "Put one on, Mara. You carried it."],
	"d_more": ["danny", "Do another one! A big one!"],
	"d_lamp": ["danny", "It's like somebody turned the light on!"],
	"m_light": ["mara", "What's a light?"],
	"f_ha": ["father", "Ha! What's a light. ... Did you hear that, Ruth? What's a light."],
	"n_laughed": ["narrator", "Everybody laughed. He had a good laugh. I still think so."],
	"r_light": ["ruth", "It's like being warm, Mara. Only from further away."],
	"n_face": ["narrator", "I have never seen my own face. But at a fire I know where it is."],
	"n_cold": ["narrator", "And I know it when somebody goes and stands in front of it."],
	"f_same": ["father", "You and me, Mara, we're the same. They look. We listen. ... Listen."],
	"f_heads": ["father", "Heads."],
	"d_always": ["danny", "He's always right. I've checked."],
	"f_now": ["father", "Now you. Nobody help her."],
	"f_table": ["father", "That's the table. Go round it."],
	"f_warm1": ["father", "Warm."],
	"f_warm2": ["father", "Warmer."],
	"f_far1": ["father", "Cold."],
	"f_far2": ["father", "Colder."],
	"f_foot": ["father", "There. By your foot."],
	"f_steps": ["father", "Two steps from the bookcase. Am I right?"],
	"f_keep": ["father", "Keep it. You earned it."],
	"n_same": ["narrator", "He was as good as I was. I had never met anybody who was as good as I was."],
	"n_fire": ["narrator", "You don't have to click at a fire. It shows you everything by itself."],
	"f_tree": ["father", "Twenty years, that took to grow. Burns nicely, doesn't it?"],
	"f_fetch": ["father", "Danny. Go and get your school bag."],
	"f_give": ["father", "Not to me. Give it to Mara. She's closest."],
	"f_in": ["father", "He won't be needing it. In it goes. Same as the wood."],
	"f_good": ["father", "There. That wasn't so hard, was it?"],
	"m_no": ["mara", "No."],
	"f_no": ["father", "No? ... Now where would she learn a word like that, Ruth?"],
	"r_no": ["ruth", "No."],
	"f_made": ["father", "Look what you made me do."],
	"n_hand": ["narrator", "I couldn't see her face. I could see his hand on it."],
	"f_two": ["father", "Two of you, now."],
	"f_cold": ["father", "Put something cold on that. We have a guest."],
	"n_nicely": ["narrator", "He had asked so nicely."],
	"n_paid": ["narrator", "I was the one who said no. She was the one who got it."],
	# --- 2. the arrival
	"n_quiet": ["narrator", "It drew everything but one place, by the swing. The rain fell there too. It just didn't make a sound."],
	"d_dog": ["danny", "We had a dog. He barked."],
	"d_car": ["danny", "That's Mom's car. Nobody drives it."],
	"r_mara": ["ruth", "So you're Mara."],
	"r_what": ["ruth", "Danny. What did you do?"],
	"d_shecan": ["danny", "She can do it, Ruth. In the pitch dark. I saw her."],
	"r_kid": ["ruth", "She's a kid. ... Not tonight."],
	"f_shoes": ["father", "Shoes. All of you. I like a quiet house."],
	"d_morning": ["danny", "He keeps them. Till morning."],
	"n_shoe": ["narrator", "After that there was only one shoe walking around in that house. And one knock."],
	"f_weather": ["father", "There. Now nothing gets in."],
	"d_upstairs": ["danny", "My room's upstairs. ... Wait! Stop."],
	"d_talk": ["danny", "The fourth one talks. And the ninth. Click. They sound empty."],
	"d_thunder": ["danny", "When they talk, he asks who it is. So you wait for the thunder. Look."],
	"d_yourturn": ["danny", "Now you!"],
	"f_stairs": ["father", "Who's that on the stairs?"],
	"d_me": ["danny", "Just me, Dad!"],
	"d_nobody": ["danny", "You did it! Nobody does it the first time."],
	"d_everybody": ["danny", "It's okay. Everybody wakes them up the first time."],
	"d_still": ["danny", "When he stops humming, you stand still. Till he starts again. That's the rule."],
	"n_nails": ["narrator", "There were three pictures on that wall. And four nails."],
	# --- 3. hide and seek
	"n_tally": ["narrator", "There were scratches on the inside of the door. In rows, like a calendar. Somebody used to count in there."],
	# --- 4. supper
	"f_glass": ["father", "Ruth! My glass. Full, this time."],
	"r_carry": ["ruth", "Take it to him. Slowly. If it spills, he'll want to know whose fault it was."],
	"d_ill": ["danny", "It's okay. I'll get it. I'll get it."],
	"f_drop": ["father", "Not one drop. You see that, Danny? And she can't see a thing."],
	"f_short": ["father", "It's short. ... Danny. Did you do that?"],
	"n_fault": ["narrator", "I spilled it. Danny said it was him."],
	"f_trick": ["father", "My boy says you can see with your mouth. Show me."],
	"f_again": ["father", "Again."],
	"n_tock": ["narrator", "It was a bad click. Slow, and wet. But I heard it come back to him. And I heard him listen."],
	"f_purpose": ["father", "Everybody in this house makes a noise. You're the first one who does it on purpose."],
	"f_school": ["father", "Danny's not going back on Monday. He'll stay home now. Like his sister."],
	"n_fork": ["narrator", "Ruth put down her fork. I think that was when she decided."],
	"r_soaked": ["ruth", "Look at the two of you. You're soaked."],
	"r_moms": ["ruth", "They were our mom's. Go on. Run your hand along them. Pick one."],
	"r_thatone": ["ruth", "... That one's her."],
	"r_anna": ["ruth", "Anna. That's all it says on the sleeve."],
	"r_booth": ["ruth", "She sang it in a booth at the fair, for fifty cents. It's the only one there is."],
	"d_notallowed": ["danny", "Ruth. We're not allowed."],
	"r_onesong": ["ruth", "He's in the bath. One song."],
	"n_colour": ["narrator", "People ask me if I know what colours are. I do. They came out of a needle."],
	"r_dance": ["ruth", "She used to dance with us. Right here."],
	"r_bowl": ["ruth", "There's a cloth in the bowl. On my table. Could you?"],
	"r_give": ["ruth", "Give it here."],
	"r_youdo": ["ruth", "... No. You do it. You can see where."],
	"n_goesout": ["narrator", "I could still see all five of his fingers. I put them out, one at a time."],
	"r_better": ["ruth", "That's better. ... You have cold hands. That's good."],
	"d_apple": ["danny", "Ruth. Look what's left. My apple."],
	"r_donteat": ["ruth", "You are not going to eat that."],
	"d_itsgood": ["danny", "... It's GOOD."],
	"d_baked": ["danny", "He burned my math homework, and he baked me an apple."],
	"n_laugh": ["narrator", "That was the first time I ever saw Ruth laugh. It went all the way up to the ceiling."],
	"d_bite": ["danny", "Here. There's one bite left. It's yours."],
	"d_goon": ["danny", "Go on. It only LOOKS dead."],
	"n_best": ["narrator", "It tasted of smoke and sugar. I've never had a better one."],
	"r_hear": ["ruth", "Do you want to hear something?"],
	"n_girl": ["narrator", "There was a girl by the cabinet. It took me a moment."],
	"n_word": ["narrator", "There was a word nobody in that house ever said."],
	"n_nevertold": ["narrator", "I never told them she was there. I should have."],
	"d_shake": ["danny", "Mara? ... Mara!"],
	"r_shake": ["ruth", "Come back. Hey. Come back."],
	"r_click": ["ruth", "Click. Go on, Mara. Click."],
	"m_sorry": ["mara", "Sorry. I suppose I got right into it. My hearing's stronger than yours, you know."],
	"d_twice": ["danny", "She always did the end twice. For me."],
	"r_thrice": ["ruth", "Three times. You always asked."],
	"m_dannys": ["mara", "Danny's blue."],
	"m_ruths": ["mara", "Ruth's yellow."],
	"m_mom": ["mara", "... What colour is a mom?"],
	"r_dont": ["ruth", "Mara. ... Don't turn round."],
	"n_behind": ["narrator", "I hear everything. I hadn't heard him."],
	"f_needle": ["father", "And the needle."],
	"n_burnthand": ["narrator", "He closed his hand round hers, and held on. It was the burnt one. He knew that."],
	"f_quiet": ["father", "There. Now it's quiet."],
	"f_night": ["father", "Good night, children."],
	"d_night": ["danny", "Good night, Dad."],
	"r_night": ["ruth", "... Good night."],
	"f_guest": ["father", "I don't hear our guest."],
	"m_night": ["mara", "Good night, sir. Thank you for having me."],
	"f_manners": ["father", "You see? Manners."],
	"f_open": ["father", "The door stays open."],
	"d_pin": ["danny", "Mom could do it without one. When the power was out. With a pin, and some paper."],
	"d_dark": ["danny", "You could hardly hear her. But you could hear her."],
	"r_whatsaid": ["ruth", "What did he say?"],
	"m_cut": ["mara", "It's cut. He's sitting down there with the other end in his hand."],
	"r_ourselves": ["ruth", "Then we go ourselves."],
	"d_ruth": ["danny", "Ruth..."],
	"r_winter": ["ruth", "Tonight. I've had everything ready since winter. Everything but one thing."],
	"m_what": ["mara", "What?"],
	"r_dark": ["ruth", "Somebody who can do the dark."],
	"r_canyou": ["ruth", "Mara? Can you do it?"],
	"m_always": ["mara", "It's always dark."],
	"d_came": ["danny", "You came! Dad, she's here!"],
	"d_thing": ["danny", "Do the thing. The clicking thing. Can you tell where I am?"],
	"d_hide": ["danny", "That is so cool. Okay, hide and seek! You hide, I'll count. There's a big wardrobe by the wall. Nobody ever finds me in there."],
	"d_count": ["danny", "One... two... three... four... five..."],
	"n_dull": ["narrator", "The potatoes tasted of hot water. Nobody said anything about it."],
	"r_dessert": ["ruth", "Don't get full, Mara. There's something else."],
	"n_first": ["narrator", "Some things you can smell before they come through the door. Nearly all of them are good."],
	"r_cake": ["ruth", "It's still warm. Careful."],
	"n_orange": ["narrator", "People ask me how I know what orange looks like. ... This is how."],
	"d_moms": ["danny", "That's Mom's. ... Ruth! That's Mom's cake!"],
	"f_whose": ["father", "Is it."],
	"f_pass": ["father", "Pass it here."],
	"f_hurt": ["father", "And put that away, Ruth. Somebody could get hurt."],
	"n_toolong": ["narrator", "She held it a little too long. All of us heard it."],
	"n_ate": ["narrator", "He ate all of it. Then he scraped the dish, and hummed what she had been humming."],
	"d_mom": ["danny", "Mom doesn't live with us anymore."],
	"f_mara": ["father", "Mara?"],
	"f_welcome": ["father", "There she is, the famous Mara. Come in, come in. Mind the step."],
	"f_leg": ["father", "Don't let the leg frighten you. Lost the real one years ago. And my eyes are nearly as bad as yours, so we'll get along fine."],
	"f_noise": ["father", "Danny doesn't make that noise."],
	"n_heardme": ["narrator", "One click. That was all he needed."],
	"n_nosound": ["narrator", "I hadn't made a sound. He found me all the same."],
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
	"r_tonight": ["ruth", "It's time. He's downstairs. He walks until three."],
	"r_three": ["ruth", "At three he counts us again. By then we have to be out."],
	"r_board": ["ruth", "One of the boards out there is hollow. Mom hid the key to the gate under it. A year, and I can't find it. You could."],
	"r_closer": ["ruth", "Lower. It got lower."],
	"r_alone": ["ruth", "I thought she'd gone without us."],
	"r_us": ["ruth", "She packed our shoes."],
	"r_gate": ["ruth", "The gate. Now the front door. His keys lie where the washing machine runs."],
	"r_eyes": ["ruth", "His eyes are no good. His ears are."],
	"r_walk": ["ruth", "While he hums, he hasn't heard you. Walk. Never run."],
	"r_clicks": ["ruth", "He hears your clicks too. Not near him."],
	"r_yours": ["ruth", "And your shoes. He puts them by the tall clock, in the room behind the couch. You'll hear it."],
	"r_go": ["ruth", "I'll stay with Danny until you've got it open. If he stops humming, hide."],
	"n_shoes": ["narrator", "Two pairs. They would have fitted a boy of ten, and a girl of sixteen."],
	"f_one": ["father", "One."],
	"f_two_c": ["father", "Two."],
	"f_three": ["father", "Three."],
	"f_three2": ["father", "Three?"],
	"f_threeq": ["father", "Three."],
	"f_all": ["father", "Everybody's in. That's how I like it."],
	"f_smart": ["father", "A chair. Clever girl. My Ruth taught you that."],
	"n_counted": ["narrator", "I had been counted. I lay there and thought: what does he do when the number is wrong?"],
	"n_notmine": ["narrator", "That wasn't my click."],
	"n_three": ["narrator", "The clock in the kitchen struck three. He has never missed a count."],
	"n_whole": ["narrator", "When it's quiet enough, you can hear a whole house at once."],
	"n_wrong": ["narrator", "That was Danny. In Ruth's room, knocking for Ruth."],
	"n_two": ["narrator", "Not that one either."],
	"f_who": ["father", "Who's that?"],
	"f_anna": ["father", "Anna?"],
	# --- 9. the axe
	"f_mother": ["father", "Your mother said no to me, too."],
	"r_axe": ["ruth", "Mara! His axe! In the block!"],
	"f_leave2": ["father", "Nobody leaves my house without saying good night."],
	"f_waiting": ["father", "I'm waiting."],
	"m_night2": ["mara", "Good night."],
	"f_bed": ["father", "Go to bed, Ruth."],
	"f_shake": ["father", "You didn't shake."],
	"n_proud": ["narrator", "He sounded almost proud."],
	"f_coldin": ["father", "It's gone cold in here. ... Somebody put one on."],
	"n_bottle": ["narrator", "He always had a bottle beside that chair."],
	"r_smell": ["ruth", "Do you smell that?"],
	"r_upstairs": ["ruth", "Danny's upstairs. ... Stay by the door! Don't move from the door!"],
	# --- 10. the smoke
	"n_lit": ["narrator", "It was the only time I ever saw that house. All of it, at once."],
	"r_calls2": ["ruth", "Danny! ... Danny, where are you?"],
	"r_cantsee": ["ruth", "I can't see! I can't see anything!"],
	"n_inthere": ["narrator", "Nobody ever finds me in there, he had told me."],
	"d_found": ["danny", "You found me."],
	"d_dadq": ["danny", "... Dad?"],
	"d_whereruth": ["danny", "Ruth's still up there."],
	"m_listen": ["mara", "Ruth! Don't look! Listen!"],
	"r_again": ["ruth", "Again! Do it again!"],
	"m_click": ["mara", "I click. You click back."],
	"r_got": ["ruth", "I've got you. I've got you."],
	"m_one": ["mara", "One."],
	"m_two": ["mara", "Two."],
	"m_three": ["mara", "Three."],
	"n_lastcount": ["narrator", "That was the last time anybody counted us."],
	# --- 11. the rain
	"r_blind": ["ruth", "I can't see. I can't see anything out here."],
	"d_mara": ["danny", "Mara?"],
	"m_hold": ["mara", "I can. Hold on to me."],
	"r_didntleave": ["ruth", "She didn't leave us. ... And tonight he would have put me next to her."],
	"r_gatekey": ["ruth", "Mom's key. You do it. I can't find the lock."],
	"m_tv": ["mara", "A television. Somebody's up, over the road."],
	"m_car": ["mara", "Car. Stay."],
	"d_now": ["danny", "Now?"],
	"r_twoclicks": ["ruth", "I can't hear you in this. Do the knocks with your tongue. Two, and we go."],
	"r_listen": ["ruth", "Mara. Listen first."],
	"w_who": ["neighbor", "... Who's out there?"],
	"w_in": ["neighbor", "Oh, my God. Look at you. Come in. All of you, come in."],
	"n_neverleft": ["narrator", "Their mother never left. She was the one place in that garden where the rain made no sound."],
	"n_hum": ["narrator", "And she hummed it to the end. It was never his song."],
	"n_unfinished": ["narrator", "He never got to the end of it."],
	"n_clear": ["narrator", "Two knocks. All clear."],
	"r_slipped": ["ruth", "Sorry! It slipped."],
	"r_broom": ["ruth", "Mara, help me find the broom. Now."],
	"r_warn": ["ruth", "Listen to me. Don't ever be alone with him. Do you understand? Tonight, put the chair against your door."],
	"r_leave": ["ruth", "Leave her alone! You are not doing this to her!"],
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
	if not LINES.has(id): # (a slip of ours: nobody says anything, and the scene goes on)
		push_error("no such line: " + id)
		return
	var who: String = LINES[id][0]
	var text: String = LINES[id][1]
	var stream := stream_for(id)
	var seconds := 1.0 + text.length() * 0.058
	if stream or _mouths.has(who):
		var p = _mouths.get(who, _narrator)
		p.stream = stream if stream else _nothing(seconds)
		seconds = p.stream.get_length()
		p.set_meta("mouth", _shape(id) if stream else _made_up(text, seconds))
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
				s = {"father": "DANNY'S FATHER", "kid": "A BOY", "teacher": "MISS ADLER", "voice": "A VERY DEEP VOICE", "all": "EVERYBODY"}.get(who, who.to_upper()) + "\n" + s
			cinema.subtitle(s, who, t + 0.45)
		await get_tree().create_timer(t, false).timeout
	speaking.emit(who, id, false)


## How open the mouth is while a line is said: one value (0..1) per 1/40 s.
func _shape(id: String) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for c in str(_shapes.get(id, "")).to_ascii_buffer():
		out.append((c - 48 if c < 58 else c - 87) / 35.0)
	return out


## Silence, this long.
static func _nothing(seconds: float) -> AudioStreamWAV:
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_8_BITS
	s.mix_rate = 8000
	var d := PackedByteArray()
	d.resize(int(seconds * 8000.0))
	s.data = d
	return s


## How a mouth would move saying this: open on the vowels, shut between words.
static func _made_up(text: String, seconds: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(int(seconds * 40.0))
	var talk := seconds - 0.7
	var was := 0.0
	for i in out.size():
		var k := (i / 40.0 - 0.1) / talk * text.length()
		var c := text.substr(int(k), 1).to_lower() if k >= 0.0 and k < text.length() else " "
		var open := 0.95 if c in "ao" else (0.7 if c in "eiuy" else (0.0 if c in " .,?!'\n" else 0.22))
		was = lerpf(was, open, 0.45)
		out[i] = was
	return out


func quiet() -> void:
	_narrator.stop()
	for m in _mouths.values():
		m.stop()
