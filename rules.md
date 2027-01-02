# Rules of the game

The logic of Echo, in one place. If a feature breaks one of these rules, the feature is wrong, not the rule. Change a rule only when the designer says so, and update this file when they do.

This is a **horror story game**. You play **Mara, eleven years old and blind**, who is asked to stay the night at a friend's house (`docs/story.md` is the map of the story). **You never see with light. Everything you perceive arrives through your senses: sound, smell, touch, heat, and the echo you make yourself, and all of it is drawn on a black screen.** The player never sees the lit world (the sighted view exists only so the developer can check what is there).

---

## 1. Sound is visual

> **If you can hear it, you can see it. If it makes no sound and you do not touch it, it is not there.**

- **Nobody glows, and nobody just appears.** A person shows because they made a sound, because an echo hit them, because you touch them, or because a fire is on them. Red belongs to the steps of the wooden leg and to nothing else about him.
- **A thing, its outline, its smell and its sound are one thing.** They come together, move together and go together, whoever is holding it. Take the orange out of the room and its colour goes with it.
- **Everybody gets from one place to another by going there.** They turn, rise, sit and walk; nobody jumps or spins on the spot. If a scene has to move somebody, the picture is black while it does.
- Everything that makes a sound is faintly visible: a weak, blurry, drifting cloud of dots on the thing that makes the sound. Never sharp. You aren't sure what it is, only that something is there.
- **Louder = brighter and more complete.** Quiet sounds show as a few scattered blobs; loud sounds fill in the whole shape. What you see is exactly as strong as what you hear.
- Sound sight is **never as clear as an echo scan** (rule 3).

### How loud something is by the time it reaches you

Every sound has its **own loudness**, and what reaches you is that loudness after four things:

1. **The object.** Each thing is different: the TV is by far the loudest, then the washing machine, then the dripping tap, the fan and the fridge, and the wall clock is barely a whisper. A fan in the next room and a TV in the next room do not sound alike.
2. **Distance.** You hear things well only when you are **close**. The level falls with the square of the distance, and past about 14 m there is nothing at all.
3. **What is in the way.** Every closed door, every wall and every floor between you and the sound cuts it down, and **they multiply**: two walls are far quieter than one. A closed door is about −18 dB, a wall about −28 dB, a floor between storeys about −26 dB. An open doorway or arch costs nothing. The sound takes the best route it can find (through an open door down the hall beats going through a wall).
4. **Its own pattern.** A ticking clock flickers with each tick. A TV that goes quiet between ads goes dark between ads.

What you **hear** follows the same numbers: quieter, and **duller** (muffled) the more is in the way. Standing right at a wall or a door, you hear a little of what is behind it. **Open the door and it floods in: louder, clearer, easier to see.** Close it and it drops away.

- **Very loud things still show a little through a wall** (the alarm clock): small and dim, but there.
- Long way round: sound coming up or down the stairwell is cut by about half a level on top of distance.
- **Short sounds** (a footstep, a door) leave a brief flash of whatever made them, with the same rules.
- **A loud place is a bright place.** Noise lights the surfaces around it, dimly and coarsely: a TV shows you half a living room, a full corridor at school shows itself. So the screen is not black all the time. Where it is quiet it is dark, and that is when you long to click.
- **One law for everything that happens** (`scripts/happen.gd`): a cup put down, a knock, a drop, a thing thrown. It happens somewhere, it is as loud as it is, it shows, and *he* hears it by the same numbers.
- **Hush.** When a scene holds its breath, the background noise falls away, and with it the light.
- **Rain draws.** Outside, every drop is a sound: the whole garden is there without a click. **One place by the swing makes no sound in the rain.**
- **Thunder covers.** While it rolls, nobody hears you.
- **Hollow things answer differently:** lower and wider. You can find a hollow board by knocking.
- **At three in the morning it is so quiet that you hear a whole house at once.** (Once, at the front door.)
- **Only recorded sounds** (ElevenLabs, free libraries). No synthesized ones.

## 2. Footsteps

- A footstep is **just a bump**: the weight landing. No pings, no squeaks, no sound effects. People differ by **how heavy and how hard** the bump is, and by their rhythm, not by a special noise.
- **Close footsteps are clear and sharp. Farther ones are weaker.** From another room, muffled and faint.
- **From the floor above (or below) you still hear them, very weakly**: the floor carries them, dull and low. You can still tell **the hard knock of the wooden leg** from a shoe, weakly. As the person comes closer it becomes clearly a footstep, then clearly *whose* footstep.
- Footsteps are also **felt through the floor** as ripples, weakened by distance.

| Who | The bump | Shows as |
|---|---|---|
| **The father** | a **heavy, slow shoe**: his whole weight, heel then sole. Then the wooden right leg: it **drags a little, then lands with a hard, dry knock**. A marked limp, an uneven rhythm | **red** |
| **Danny**, your friend | light and quick (wet from the rain, later in his socks) | **blue** |
| **Ruth**, his sister | light, even, careful | **yellow** |
| **Everybody else** | a shoe bump | white |

- **Build changes the silhouette and the weight of the step.** Bigger or heavier people have a different outline and heavier steps. Everyone has a real human silhouette (that is how you read them).
- **The bad person's steps come through the floor.** Each one makes the dots jump, the more the closer he is (up to about 8 m), and the peg harder than the shoe.
- **Colour on a step means you know the person.** "I know your steps."
- **Mouths move** when people talk, and a voice lights its face. The light comes up softly when somebody begins, stays between the words, and goes down the same way: never on and off like a lamp.
- **A face is simple.** You are blind: of a face you know the shape. So its dots may lie close together, but there is little on it: a brow, a nose, a mouth, a round chin, eyes without pupils, soft shadows. Every detail more makes it strange.

## 3. The echo (the tongue click)

- Click (Space / left mouse) and a sound wave goes out **from your position**, in every direction at once, like a real sound: it reaches **near things first and farther things a moment later**. It is not a sweep across the screen: it spreads from where you stand.
- **The house has fixed dots.** Every surface carries its own dots, always in the same place: **scattered at random** over walls, floors, ceilings and furniture (never rows and columns), and **close, bright lines of dots on every edge and corner** (wall corners, door frames, table edges, shelves), so the structure of the house is what you see. An echo only decides which dots light up. **The dots are alive:** each has its own size (a few are much bigger and softer), drifts a little around its place and breathes in brightness.
- **Brightness is distance.** A dot lit by a scan is as bright as its distance from where you stood allows: near = bright, far = dim. Surfaces that faced you squarely are a little brighter; edges and corners are always the brightest.
- **The capture is instant.** The scan records the world exactly as it was at the moment of the click: a person walking shows in one pose, never smeared or with a tail. A door that was swinging shows where it was at that moment.
- **The reveal is one ring going out from you.** One wave leaves your feet and travels outward across the floor and up the walls; each dot lights as it reaches it and **stays lit**. No flash, no dimming afterwards: one clear scan, every time. **The echo only reaches about 4 m** (a few steps): beyond that, nothing comes back, and dots dim toward that edge. The ring is fast, like sound: about a third of a second to get there.
- The result is a **snapshot of where you stood**, fixed in the world: **turn your head and look around inside it**. It does not move with you.
- **Scans add up.** A new click does not wipe the old one: it scans again, and what it reaches lights up on top of what you already have (the last 4 scans are kept).
- Scans **hold while you stand still**. **The moment you press a movement key they fade**, gone about 0.6 s later, however far (or little) you walk. A scan made while you are already walking shows once, then fades.
- **You don't see through walls.** What you scanned stays where it is in the world; once you walk away, the walls, floors and closed doors between you and it hide it, as they would for anyone.
- **Shadows are not left black.** What was hidden behind something (from where you stood) is filled in by the wave bouncing, as **smaller, much dimmer dots**.
- **Everything you can interact with** (doors, the TV, the alarm clock, anything you can pick up) shows in **much better detail**: dots that follow its edges, rims and corners, so you can tell what it is from a few metres away.
- **Doors are always picked out clearly**, so you can find the way out.
- A short cooldown stops click-spamming (0.45 s).
- Materials are deliberately few (see rule 7): **solid** (default), **hollow** (dots breathe), **glass** (patchy, shimmering), and the **people** materials.
- The echo catches people as dense, unbroken white dots (never patchy), with a **clear outline of the body as seen from where you stood** (head, shoulders, arms, legs), so a person always reads as a person. Only the wooden leg is red in a scan. People show from your **latest scan only**, so you never see several copies of someone.
- **You can click at every moment**, also in a cinematic one. But there the echo is gone again after a second or two: the scene has to be enough by itself. (One place takes your click away: the song, rule 6b.)
- **A click turns no heads.** Whoever knows you knows what it is. People look at you for it only where the story says so: the first time in class, when he asks to see it at supper, in the silence when he has called you. (By night he still hears it, and comes.)
- **A click goes through smoke** (rule 6). Nothing else does.
- **He clicks, too.** He learned it from you: slow and wet, a wave in a dirty green light, that is not yours and throws *your* shadow on the wall.

## 4. Smell is colour

- What smells has a colour, whether or not it makes a sound: food (an orange, fried chicken, whatever is on the stove), coffee, chalk dust, whisky (amber).
- **A whole apple smells of nothing.** Somebody has to bite it first; then it smells, and red.
- **Green is his.** No food, no song, nobody else is ever green.
- Smell shows as the **shape of the thing in its colour**, and **steam rises from it**, animated, in the same colour. **Only close up**, and not out of another room.
- **A smell goes somewhere.** It drifts, turns with the draught, thins out and is gone. You can follow one back to where it came from.
- **The father smells green.** When you meet him it is only his breath: a cloud from his mouth when he speaks. Chapter by chapter it is on his clothes too, and by the night it stands round him wherever he is. It follows his temper: little when he is kind, thick when he shouts.

## 4b. Taste comes out of your mouth

> **You see what you taste where you have it: at your mouth, below the middle of the picture. It grows from there.**

- **Its shape is the kind of taste:** sweet swells in round rings, sour shoots out thin and quick, salt sparkles, bitter creeps low to the sides, smoke curls up in threads, and what is warm and fat and good rolls up in broad bands.
- **Its colour is the colour the thing smells in.** Taste is smell with its mouth full.
- **How far it comes is how good it is.** Dull food never gets further than your mouth. The best thing you ever ate is the whole picture.
- Every bite is a wave, and every time you chew. A thing changes while you chew it: an orange is sour first and then sweet.
- **As long as your mouth is full, everything else steps back**, sounds too. When you swallow, it goes down again, and the room comes back.
- What you eat you brought there yourself: your own hand comes up from below.

## 5. Touch is visual

> **What you touch, you see, for as long as you touch it.**

- Anything you touch shows as a **clean white outline** of the object (its silhouette and its edges). You are touching it, so you know exactly what it is. Then you let go and it is gone: you are not touching it any more.
- **Your own hands you know without hearing them.** They show while they do something: softly on the way, fully where they touch. When they hang at your sides they are not there.
- **Nothing gets into a hand by itself.** Your hand goes to the thing, closes on it, and only then is it yours; and the same for everybody else. What lies on the floor you bend down for, and come up with. What you put down, your hand puts down.
- **What you hold** is really in your hand: between those fingers, with its outline and its smell, until you put it down.
- **A door you open** is outlined while it swings, so you see the door opening; afterwards it disappears again.
- **The TV**: press E on it to turn it off (or on). You see it while you press it, and once it is off it makes no sound, so you stop seeing it as a sound too.
- **The alarm clock**: the same, you see it while you wind it.
- **Your reaching hand.** Within arm's reach (about 0.75 m) of a wall or a piece of furniture you are facing, your hand is on it: the **patch of surface under your hand** (about 0.75 m around it) shows as dots, with no echo needed, so you can feel your way along.
- **Your feet.** Each step shows the **patch of floor where you put your foot down** (and the foot of anything standing there) for a moment.
- **Bumping into things.** Walk into a wall or a piece of furniture and you feel it: the patch you hit shows for a couple of seconds, with a soft thud (which the bad person can hear from 3 m). Things you can use (a door, the TV, something to pick up) show whole, as their outline, while your hand is on them.
- **Touching a person** shows them from the place you touch: it spreads from the hand over all of them, and holds as long as you do.
- What somebody draws or scratches (chalk on a board, a tally inside a wardrobe) you see by its sound, or under your fingers.
- Touched things have **no colour**: touching tells you the shape, not the smell. (Except what the story gives a colour: his blood on your hands.)
- E opens and closes doors, picks up and puts down small things, and uses things (TV, alarm clock).

## 6. Heat is visual

- **A fire needs no click.** The flames show by themselves, everything that faces them glows, and whoever stands in front of them throws a shadow up the walls. Embers do it faintly, a match for a moment.
- **Heat stays on what it touched:** a burnt hand glows, and so does a face that was hit, until something cold is put on it.
- **You cannot walk into a fire.**
- **Smoke hides everything you hear and feel the warmth of**, more the further away it is. It rolls under the ceiling toward an open door: follow it, and you are out.

## 6b. Music is colour

- There is one song (their mother's record). **It paints whatever it reaches**, and flows out of the room by the doors and down the stairs. High and low notes have different colours; faces take them on.
- **Where the father stands the colour goes out.**
- **On the record there is one voice, and a small music box that goes with it**: the box plays by itself while she breathes in, a drip keeps the time, a low bell walks under it.
- **Louder, never faster.** Danny and Ruth ask you to turn it up, and you do: a knob, three marks. The louder it is the more of the room it has; at the top it takes you with it.
- **It takes your click, too.** The first ones come back late, smeared and in tune. Each comes back weaker. Then you click, and there is nothing. When the song is over your click is your own again.
- Once, in Ruth's room, the song lets the whole room go. That is the only place where the camera is not your eyes, and the only one with every colour there is (but green).

## 6d. Slow moments

> **A few times everything gets slow, and a letter stands in it. You press it, it bursts, and time runs on.**

- **Nothing ever stops.** Everybody goes on with what they are doing, five times as long, and every sound gets deep and long with them. Only your heart beats as before.
- The letter is made of what was glowing a moment ago, and it is dark inside, so that you can read it in front of anything. Under it stands the same letter in braille.
- **You never press just any letter. You write a word, and what you write happens:** M-O-M and she is there, N-O and you hold on to the bag, H-A and nobody can hold it in any longer.
- You can also not press it. Then it goes by itself after a while, weaker, and the scene goes on without you.
- One word in a chapter, at most two. It belongs to a moment that you would want to last.

## 6c. The house

- Two floors: living room (with the hearth and his armchair), hallway, kitchen, laundry, back hall, bathroom, study, bedroom, workshop, a dining room nobody eats in any more (west of the living room), and upstairs a corridor, landing, guest room (yours), bathroom, kids' room, storage, the father's room and Ruth's. In front of it the garden: porch, path, swing, their mother's car, the gate. Far away from it: the school corridor with its storeroom and a classroom, and the room all this is told from.
- **Every room can be known without seeing it:** a smell of its own, and nearly every one a sound of its own. Your room and Ruth's are the silent ones.
- Objects make physical sense: everything rests on something, hangs from a wall, or is mounted on a ceiling. Nothing floats and there is no random clutter.
- **Nothing goes through anything.** Not a hand through a table, not an elbow through a belly, not a person through a chair. What is in the way is gone round, or it gives, or it stops you.
- **Things have laws of their own.** From the moment nobody holds it, a thing has only its weight: it falls, knocks, tips over, rolls, drops down the stairs, and stays the way it has come to lie. A mug ends on its side, a ball runs off, a coin rings and falls over, a plate breaks. Every knock on the way is as loud as it is hard, and *he* hears it. What hangs from a hand swings.
- **You move the furniture that can be moved.** Walk into a chair and it gives way, scrapes, and is heard. A door stops at whoever stands in it, and pushes what stands behind it along.
- The house is not silent: TV, fan, fridge, clock, dripping tap, washing machine. They all show (rule 1) and help you orient.
- Two of the stairs creak: the fourth and the ninth.

## 7. Keep it minimal

- Visual language: **monochrome dots**. Colour only ever means something: smell, whose steps, heat, music, blood.
- **Models are built realistically, but graphics don't matter.** The player never sees textures, colours or lighting: only the **structure** of things (their real shape) shows up, in dots and outlines. So models use flat colours and simple materials, no real lighting: no lamps that light rooms, no shadows. Small things you can pick up get the most careful shapes (a mug with an inside and a handle, a hammer with a claw, keys on a ring), because in an echo the shape is all you get.
- Echo materials: 1 solid, 2 hollow, 3 glass, 4 person, 5 wooden leg, 6 door. Don't add more without the designer asking.
- What you can do is written on the screen only when you need it, in capitals, with its key. It goes away by itself, **comes back if you take long**, and the pause screen says it, too.
- **Tab** shows a debug view (flat, with one light and no shadows) so the developer can see the house. It's not part of the world's logic.

## 8. Your body

- **You are a child: your eyes are 1.2 m above the floor**, as high as Danny's. Everybody else looks down at you.
- **You walk slowly and carefully** (about 1.5 m/s). **Shift runs** (3.3 m/s): fast, but loud.
- The view is a head on a neck, on a body that has weight: it **dips and sways with each step** while your eyes stay on what is ahead, it leans into a turn, takes a moment to get going and swings on when you stop. Every stair lifts you, and after running you breathe hard. Backwards and sideways you are slower. Held still, it drifts a little; something loud makes it start; when the story turns it, it turns as a head does, and your own mouse is never held back. ("Shaking" in the settings takes all of it away.)
- **Everybody has weight.** They lean into setting off, swing on after stopping, go round corners in a curve, look where they are about to turn, and turn on the spot in small steps. Their feet stand on what is under them, and do not slide.
- **People make room.** You are not solid to them and they are not solid to you, but nobody stands in anybody: they step aside, and whoever you run into sways, and looks at you.
- **Nothing is ever done twice in the same way.** No two steps, reaches or looks are alike. People notice a moment late, look in quick moves and rest in between. **What falls gets faster until the floor stops it**, and that is when you hear it.
- **Your own footsteps are heard and seen**: a soft bump and a faint ripple at your feet when you walk, louder and stronger when you run.
- **Fear follows how close the bad person is.** Nothing beyond about 9 m; most of it comes in the last few metres; full when he is a step away. A wall, a closed door or a floor between you takes some of it off. It is worse while he is coming for a sound. It rises quickly and settles slowly.
- **Your heartbeat** starts when he is near and speeds up as he closes in (about 62 to 150 beats a minute).
- **Fear shows:** the dots tremble and the edges of the view close in, pulsing with each heartbeat. This is the only warning you get that does not need a click. Anything that comes out of nowhere does the same all at once, and it takes a few seconds to pass (`fear.startle`; the stings do it by themselves).
- **Your state of mind is how well you see.** It is in every dot: the room's, the people's, the outlines, smells, smoke, flames. Afraid, each one shakes by itself, fast and small. When you cannot think straight (coming round from the music, a thought too big to hold, too much to take in, smoke, a blow) they all sway slowly together instead, like weed in water, and clear as your head does (`fear.wander`). Outlines and what you hold only shake, never sway: what is under your hands stays where it is. Nothing says it in words.

## 9. The story

- The game opens on a **main menu**: Continue, Begin, Chapters, Settings, Quit. Twelve chapters; the one you got to is saved, and being caught starts it again.
- **Free hunt** (in the chapter list) is the house with only him in it (rules 10 to 12).
- **Everybody acts on what they want, think and fear in that scene.** Nobody stands about waiting for a line.
- **It gets worse one step at a time**, and every step is pushed back against before the next. Whoever makes a mistake in this house, **somebody else pays for it**.
- **He is part of your evening.** You have to deal with him: carry his glass, chop his wood, click for him, say good night.
- **Every scene gives you something to do** that belongs to it.
- **The knocks:** one, he is coming; two, all clear.
- **What he does is violence and fear, and it is shown. Nothing sexual, ever, not even as a hint.** Children are always dressed. He never crosses the threshold of a child's room at night: he stands outside and counts.

## 10. He hunts by ear

- **He looks for you by sound, and only by sound.** He never knows where you are, only where the last thing he heard came from.
- **What he can hear, and from how far in open air:** your tongue click (8 m), running (9 m), careful walking (2.5 m), a door you open or close (7 m), the locked front door rattling (9 m), the alarm clock ringing (16 m: a lure). Standing still is silent.
- **What is in the way counts**, with the same numbers as your own hearing: a closed door, a wall or a floor between you shortens how far a sound carries (a closed door to about a third, a wall to a fifth).
- **When he hears something he goes there**, round the furniture, through doorways, up the stairs. He **hurries if it was close** (within 4.5 m): then he is faster than your careful walk. He **opens closed doors** in his way, and you hear them.
- **At the place he stands and listens** for about 4 seconds, then goes back to his round.
- **His round** at night is below you: kitchen, hallway, living room, the big table and the tall clock, the front door, back hall, the foot of the stairs, where he listens up. He hums while all is well. When the humming stops, he has heard something. (In the free hunt he starts upstairs, and stays out of the living room.)
- **On his round he sees that everything is where it belongs,** and each thing sounds like itself: he puts the knife straight on its board, cleans your shoes once more, tries the front door. So you can hear where he is, and about how long he will be there. **What you have taken is missed:** then he stops humming, looks where a child would hide, tries the front door, and only when it is shut does he hum again. Each thing once.
- **Children make room.** Whoever stands in your way steps aside when you go on walking into them, and whoever holds your hand comes round behind you when you turn. He does not: nobody pushes him.
- **With the light off he clicks**, every ten seconds or so, seven metres far. You hear him breathe in first. If nothing stands between you, he has found you: be behind something, or in it.
- **You can lure him:** anything you throw makes its noise where it lands. The coin he gave you rings.
- **If he comes within reach (0.85 m) with nothing between you, he has you.** Touch is visual: for a moment you see all of him, outlined, right in your face. Then black, "He found you.", and the level starts again.
- So: click as little as you dare, move away from where you clicked, then stand still while he passes.

## 11. Hiding

- **E on a wardrobe gets you inside it; E on a bed gets you under it.** E again and you are out, where you stood before. (Four wardrobes, and every bed.)
- Hidden, you can look and click, not move. You see only through the crack: an upright slit from a wardrobe, a low flat slit from under a bed.
- **Hidden, he cannot find you**, even standing right next to you... **unless he hears a sound come from your hiding place.** Getting into a wardrobe is heard from 4 m, sliding under a bed from 2 m, and a click from inside from 5 m (muffled). If he heard it, he knows: he comes, opens it, and has you.
- **He searches, once.** When he has heard something and found nothing, he goes to the nearest wardrobe (or the big table) and knocks on it, and listens. Keep still in there, and he goes.
- **To get out you need two things:** his keys, which jingle, and your shoes, which stand by the tall clock. In any order.
- So hide before he is close, and then be silent. Your heart will tell you how near he is.

## 12. The keys and the front door

- **The front door** (living room, south wall) is the way out, and it is locked. Trying it without the key rattles it loudly.
- **The keys:** in the story they lie on the washing machine, which makes them jingle. In the free hunt they are in one of several places, different each time. Pick them up (E) and carry them to the front door: E on the door with the keys in your hand.
- At the front door there are three keys on the ring, and the lock is loud: try them while something else makes a noise.

## 13. Not yet (ideas that follow the rules but aren't built)

- More slang, curses and references to today in what the kids say (`docs/ideas.md`).
- Recordings for the newer lines (they are subtitles, with a mouth that moves), and the father's own voice.
- The echo wave itself being weakened by closed doors.
