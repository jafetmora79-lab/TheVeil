# THE VEIL - the whole story, as it plays

Written from the game's code and dialogue on 2026-12-24, not from the plans. Every spoken line below is pulled from the game (`docs/story/tools/make_script.py`; edit `script_source.md`, never this file).

- *Italics* are what happens. **CHOICE** is a decision, with what it changes. **DANGER** is an attack, with what it costs.
- Part 2, at the end, lists what did not make sense: what is fixed, and what is still your call.

**Who:** YOU (the player). EDDIE, clerk of the game shop. MARCUS, looking for his son. NOAH, 13. RUTH and SARAH, hiding in a bungalow. DAVID, clerk of the supermarket. THE OLD FARMER, never seen.

**What hunts you:** the COLOSSUS (tall, an eye of light), HOUNDS, SKITTERS (many legs, fast), TENTACLES (up through the ground), GRIMTALONS (flying), the SHELLCRAWLER (a great crab).

**The rule in every scene:** while you are in a talk, a choice or a held moment, nothing can bite, grab or reset you.

---

# ACT ONE - FRIDAY

## Chapter 1. An Ordinary Evening
**Your house. Friday, 6:42 PM. You are alone.**

{{wake}}
*The fridge is empty but for a dented can and some water. The calendar says Friday. The console has nothing new on it.*

{{fridge_empty}}
*You take the keys and drive. On a straight stretch through the woods a deer trots out, well ahead. You stop. It looks at the lights, then back at the trees it came from, and is gone.*

{{deer_stop}}
{{deer_go}}
*You roll on, eyes back on the road. A second deer runs into the right side of the car: the window bursts in, the door mirror is torn off, the engine dies. It stands at the broken window, dazed, shaking its head, and looks in; then it is gone behind the car. A third leaps across right before the bumper. Four more run past, all the same way. From the trees: two slow, heavy steps. (The window and the mirror stay broken.)*

{{deer_hit}}
{{deer_from}}
{{deer_restart}}
{{deer_after}}

**It ends when** you reach Main Street.

## Chapter 2. One Last Stop
**The supermarket and the game shop. Evening, people about.**

{{town}}
*A police officer, Joan at the pumps and a few neighbours pass the time of day. Soup, water and snacks go in the basket; the cashier rings them up. Across the road Eddie sells you a horror game. Walk out without paying and you are called back.*

{{market_checkout}}
{{eddie_buy}}

**It ends when** both errands are done.

## Chapter 3. The Veil Arrives
**Whichever shop you finished in. The lights stutter.**

{{p3_fog}}
*You step outside. The fog is a wall. The Colossus walks through it. A police officer waves people inside and a Grimtalon takes him off the street. Then the Colossus's eye opens and finds you.*

*The supermarket doors have died. Eddie shouts from the game shop.*

{{p3_doors_dead}}
{{p3_eddie_over_here}}

**DANGER:** tentacles break up through the road on the way. A hit costs health; at zero you die and retry.

*Marcus is already in the shop. Eddie runs ahead and holds the stock-room door; you go in, Marcus comes last and shuts it. You sit in the dark on boxes.*

{{p3_seated_a}}
{{p3_seated_b}}

*If you try your car in the mist: it starts. The lights come on, and something is standing in them. The lights sink, and everything in the car dies at once. In the dark it is on the bonnet, against the glass, then up on the roof; you throw yourself out of the seat, and it is on you.* **DANGER:** *click it off. Too slow and it bites (it cannot kill). It dies where you fling it.*

{{car_starts}}
{{p3_car_dead}}

*Black. "2 HOURS LATER."*

## Chapter 4. The Last Open Door
**The game shop, then the street. Night.**

{{p3_lights}}
*The three of you cross together. A great tentacle comes up in the street and the walk becomes a run.*

{{p3_eddie_run}}
*The biggest one stands in the middle of the road. You go round it.*

{{p3_run_round}}

**DANGER:** the road breaks open beside you again and again: LEFT, RIGHT or DOWN in time. A miss costs health. Eddie and Marcus run with you and cannot be lost.

{{p3_run_almost}}

*Inside, Eddie turns to the doors.*

{{p3_secure_ask}}
{{p3_doors}}

## Chapter 5. Lock-In
**The supermarket. The first night. You, Eddie, Marcus.**

{{p4_start}}
*You find the flashlight at customer service, reset the breaker box in the back room one breaker at a time, pull down the loading door and push stacked pallets against both ways in. Then the argument.*

{{p4_talk}}

**CHOICE 1 - "We can't just leave Noah out there."** *Marcus trusts you more: it matters in Chapter 10.*

{{p4_choice_noah}}
*You and Marcus step out of the front doors, and he calls.*

{{p4_noah_call}}
*Somebody small is crouching on the roof across the street, against the pale of the mist.*

{{p4_skitter_seen}}
*It unfolds. Eight legs. It drops to the street and comes.*

{{p4_skitter_run}}
*You are inside, but it is in the gap of the doors before they meet, reaching for your face. You force them shut on it.*

{{p4_skitter_jam}}
*It climbs the glass, belly to you, and its steps go over the roof above your heads, and away.*

{{p4_skitter_after}}

**CHOICE 2 - "We should wait until morning."** *Nobody goes out. All night something bangs on the back door.*

{{p4_choice_wait}}

*There is a couch in the back office: yours. Eddie gets the two-seater, Marcus the armchair.*

{{p4_couch_talk}}

*"SATURDAY."*

---

# ACT TWO - THE SUPERMARKET

*From here to Chapter 10 you can also go out scavenging with a companion, and are handed a pistol with six rounds. All optional. Out there the danger rises the longer you stay: Hounds, Skitters, a tentacle, and Grimtalons that dive while you have three seconds to crouch. Once, on some run, a wardrobe you open already has a Skitter folded up in it. The bag holds 8 kg of supplies. Once a day somebody asks for one thing (a tape, a watch, a first aid kit for whoever is hurt): brought, they trust the player more; promised and forgotten, less. Marcus can be lent the gun for the length of a run. A second run on the same day is darker and worse, with better finds.*

### Your car (optional, Chapters 6 to 10)
*Every evening in the supermarket, from here to Chapter 9, you settle the night: who eats, who gets medicine, who keeps watch, how many boards go on the back door. Something tries that door each night (not after Chapter 9's attack). It holds, or you hold it yourself, or one gets in and it costs supplies and perhaps hurts whoever kept watch. Whoever went hungry while you ate says so in the morning, trusts you less, and is too weak to go out until fed. Nobody dies of it.*

*Your car was stripped in the night. Eddie found out while you slept, and brings it up again at the doors.*

{{cq_eddie_idea}}
*Four things are missing. The petrol can at the station is empty: you pump it full, quietly or not, and if the old pump gets too loud a Skitter is on you from behind: click it off, and start again where you left off. The van's battery has to be loosened and heaved out, and then something under the van has your leg. Of six fuses one is whole, and pulling it sets the horn off: tear the wire out before it calls something. The relay is in the pickup the Shellcrawler guards. Then each part is fitted by hand: a clamp on the wrong post bites.*

*The first time you come near the station, Joan runs for the pumps with two Hounds behind her. She falls, the can and a box of rounds fly out of her hands, and before she can get up they have her by the ankles. They drag her, clawing at the concrete, off into the trees.*

{{lt_joan_scream}}
{{lt_joan_after}}

*When the shelter begins to give, he asks once more.*

{{cq_eddie_last}}
*Once it runs, at the doors, before the first drive:*

{{cq_eddie_road}}

*Every road out of Greyhaven goes into the mist, and comes back in on the same corner. Nobody has to believe Eddie: drive out and see.*

{{road_out_first}}

*What the car is good for: your own house on Maple Avenue, a long way out. Two cans of petrol in the garage every day, food and water in the kitchen, a box of rounds on the dresser, more along the street. And the pump at the station fills the tank as often as you like, as long as you can bear the noise. (What does lead out is under the ground: Chapter 16.)*

**WHAT IT CHANGES:** with the car running, Chapter 11 is a drive instead of a walk.

### The way through the woods (optional, supply runs of Chapters 6 to 9)
The first time you go out for supplies Marcus calls after you from the doors:
{{trail_told}}

A dirt path runs from the dead end south of Main Street to the back of your house: half as far as by road, and no petrol. It goes on the map once you have walked on it.
- **The old camp.** A torn tent, a cold fire, something dragged off between the trees, and a name badge.
{{trail_badge}}
- **The hunting cabin.** The door shuts, and there is a cot to hide under. The window at the back is broken inwards.
{{trail_cabin}}
  Two notes lie there. The hunter's: he found a girl from the market at the camp and gave her the bed; things sit in the trees; stand still when the birds stop; his brother, four years dead, calls him from the path at night. Hers: he went out in the morning, now he is at the window asking to be let in, with his own voice, and he does not use his key.
- **The lookout.** From the top you see over the mist, and what is worth fetching goes on the map. Whoever is with you waits below. On the way down a Skitter comes up the stairs.
- **The quiet.** The birds stop. Stand still, or go slowly, until they start again. Run, and what listens comes for you. Sarah hears it coming before you do.
- **In the trees.** A Skitter waits up a trunk by the path. Seen in time it comes down and hunts; walk under it and it is on you.

## Chapter 6. The First Search
**Morning. The supermarket, then the cottage behind it.**

{{c5_eddie_morning}}
{{c5_eddie_car}}
{{c5_marcus_morning}}
*Marcus gives you the town map. You and Eddie search the cottage: kitchen, nightstand, bathroom. A radio speaks.*

{{c5_radio_broadcast}}
{{c5_radio_eddie}}
*Something throws itself on the kitchen window and feels over the glass. Then it comes in through it, on to you.* **DANGER:** *click it off before it bites. It dies on the kitchen floor, and more steps go over the roof.*

{{c5_window_after}}

*They leave. Behind them another one comes in through the broken window: the house is theirs now. Eddie:*

{{c5_house_taken}}

**DANGER:** *whoever goes back into that house does not come out again. (Eddie shouts a warning at the steps first.)*

*Next door a front door opens. A man in a green store apron, on the porch:*

{{c5_david_calls}}

*You go over to him:*

{{c5_survivor}}

*Or you walk off home, and he comes running after you:*

{{c5_david_runs}}

{{c5_survivor_street}}

**CHOICE:**
- **Bring him.** *He walks back with you. In the store he has a few words for you every day, until the night of Chapter 9.*
- **Tell him where.** *He goes back in for his things. The next morning he is at the doors, and you decide again.*
- **Leave him.** *He goes back in. The next morning he is at the doors of his own store all the same, and you decide.*

{{c5_report}}

*If you brought David:*

{{c5_report_survivor}}

*If you told him the way:*

{{c5_report_david_told}}

*If you left him:*

{{c5_report_david_left}}

## Chapter 7. Voices in the Mist
**The next day. The bungalow two lots further on.**

*If David did not walk back with you yesterday, there is a knock at the front doors before anything else. (The same scene is played for Ruth and Sarah in Chapter 8 or 9.)*

{{door_knock}}
{{door_david_told}}

**CHOICE - let him in, or do not.** *Let in, he is one of you from now on.*

{{door_david_in}}
*Turned away, he walks back into the mist and is never seen again. In Chapter 10 there is nobody for the Hounds to drag out of the front of the store.*

{{door_david_no}}

{{c6_marcus}}
{{c6_ruth_sarah}}

**CHOICE:** invite Ruth and Sarah (they walk with you now), give them directions, or leave them. *In the last two cases they come to the doors by themselves: told the way, the next morning; left there, the morning after.*

*A voice, deeper in the houses.*

{{c6_voice}}
{{c6_voice_eddie}}

**CHOICE - check it, or go home.** *Either way a Hound is there: on the way home if you do not check.*

*If you check: in the back alley a Hound stands with its back to you. The voice comes out of it.*

{{c6_mimic_1}}
{{c6_mimic_eddie}}
*It turns round, and says it once more, far too low.*

{{c6_mimic_2}}
**DANGER:** it has your leg: click it off. Then run, clicking, down the alley, up the street and in at the doors of the store, and jump what lies across the way with Space. Too slow and it has you, and you retry.

{{c6_run_on}}
*The doors are pulled shut behind you. It throws itself at the glass twice, and goes.*

*If you went home instead:*

{{c6_hound_seen}}
**DANGER:** it must see or hear you. Run and it chases; the others scatter and meet you at the doors. One bad bite kills you and you retry.

*Back at the store, if you checked:*

{{c6_report_dog}}
*If you did not:*

{{c6_report_b}}

## Chapter 8. A Trace of Noah
**The day after. You and Marcus. The old service road.**

{{c7_marcus}}
{{c7_eddie}}
*You walk the empty road west.*

{{c7_birds}}
**DANGER:** twice the Grimtalons come down the road. Crouch at once and they pass over; miss it and they tear at you; miss both and one carries you off, and you retry.

{{c7_birds_after}}
*A sedan stands where the asphalt ends. Skitters are all over it.*

{{c7_skitters_intro}}
*You throw a bottle through the window of another car. Its alarm draws them off.*

**DANGER:** go close before that and one lunges: it hurts, it cannot kill.

{{c7_backpack}}
*You lean in for it. When your head comes up again there is one on the roof, face to face. It comes down on you. **DANGER:** click it off before it bites.*

{{c7_on_the_car}}
*Inside, a little bus on a keychain with one eye missing (you will need to remember it), and a note: "A man said he knew somewhere safer, outside town. He said there's a house near the farms. I'm going with him."*

{{c7_note}}
{{c7_road}}

**CHOICE - go further, or go home:**
- **Just to the barrier.** *Marcus remembers it: in Chapter 10 he holds out longer.*

{{c7_road_promise}}
*At the end of the asphalt somebody has left a box with water, a can and painkillers, and there are tyre marks round the barrier. By then the Skitters are close.*

{{c7_road_end}}
- **Go home now.** *You keep a better start on what is out here.*

{{c7_road_safety}}
*On the way home the Skitters come back for you. Marcus shouts, Eddie holds the doors.*

**DANGER:** they catch anyone who stops. Lose the last struggle at the door and you die and retry.

*The doors shut. They run up the glass, scrabble at it, and scatter into the mist.*

{{c7_pack_gone}}

{{c7_report}}

---

# ACT THREE - THE SHELTER BREAKS

*If Ruth and Sarah did not come with you, they are at the doors now, or one day later.*

{{door_rs_told}}
**CHOICE - let them in, or do not.**

{{door_rs_in}}
*Turned away:*

{{door_rs_no}}
*Without them the story goes on with whoever is left: Marcus gives you the gun, Eddie is the one the Hound bites, and only Eddie, Marcus and Noah can still be there at the end. With nobody let in and Marcus lost, it is Eddie and you.*

## Chapter 9. Something at the Doors
**The supermarket. Everyone is here: Eddie, Marcus, Ruth, Sarah, David.**

{{c8_eddie}}
*Then Eddie says who came in during the night: Ruth and Sarah if you did not invite them, David if you did not bring him. Four versions, by what you did. If you walked away from the bungalow:*

{{c8_arrived_rs_left}}
*Marcus says what it takes: boards, a hammer and nails, and tape for the wiring. You push the pallets back against the door yourself, lift three boards across it and nail them to the wall. The power fails. You tape and screw the loose cable down at the panel.*

*Back in the store you go and stand with the others behind the doorway, everybody at their own place, and Eddie has his say about the lights. Then something hits the door three times, in plain view down the corridor, and it gives.*

{{c8_impact}}
**DANGER, no health at stake:** *a Hound has David by the ankle and drags him out through the corridor. Reach him and it is a tug-of-war.*

{{c8_cashier_dragged}}
- **You reach him and win the struggle:** he lives, with a ruined leg.
- **You reach him and lose:** he dies. They know you tried.
- **You stand there:** he dies, and Ruth says so.

*It comes back in and takes Sarah by the arm. You pull her free, you and Eddie shove the shelves across the door while it throws itself at them from behind.*

*Sarah is hurt whatever you do. Medicine now makes her steady; without it she is badly hurt for the rest of the story.*

{{c8_aftermath}}
*Night. You lie down on the couch at once; nobody goes out any more today.*

*You wake in the dark and cannot move. Something crosses the ceiling, lets itself down on a thread, turns its face to yours, and strikes. Black. In the morning the thread still hangs there.*

{{c9_cannot_move}}
{{c9_only_a_dream}}

## Chapter 10. The Fall of the Supermarket
**The next day.**

{{c9_decision}}
*You pack: medicine, food, water. Then:*

{{c9_warning}}
{{c9_front_assault}}
*Three Hounds come out of the mist and throw themselves at the glass. You run to the back; you and Marcus haul the shelves off the door. Eddie, Ruth and Sarah go through. The front doors give.*

*If David is alive, he freezes. Two of the Hounds take him by the ankles and drag him the length of the store and out of the front. Then they come back.*

{{c9_clerk_taken}}
*You turn back to the shelves. You push; Marcus stands beside you with the officer's gun and keeps them off, six rounds.*

{{c9_push_back}}
{{c9_marcus_empty}}
*The third Hound gets him by the leg.*

{{c9_marcus_grabbed}}

**CHOICE - "MARCUS IS DOWN":**
- **Go back.** *You run to him; a struggle. Win: he lives, and limps from now on; the Hound comes at you, you kick it away, and you both run for the back. Lose, or come too late: he is dragged away.*
- **Keep running.** *He is gone. The others know it was you:*

{{c9_outside_left}}
*A house on the way. You walk in, the others behind you; the last one shuts the door, everybody finds a place, and they talk. Then it goes dark, and the next chapter begins in the same room.*

*From here the story has two versions, with Marcus and without. The supermarket is lost. The car, if you fixed it, stands in the middle of them.*

{{c9_road_alive}}

## Chapter 11. No Safe Road
**The same day. Out of town: on foot, or in your car if it runs.**

{{c10_plan_alive}}
### If the car runs
*Eddie has pushed it to the road behind the house, lights off.*

{{c10_car_idea}}
**CHOICE:** get in, or walk past it (it stays behind for good).

*It dies once before it stays running, and they hear it.*

{{c10_car_go}}
**DANGER:** you drive. Skitters run beside you and jump on the bonnet: swerve and they fly off. A tentacle comes down across Oak Street. Every hit costs the car; when it has nothing left, or no petrol, it stops and you go on by foot.

*You reach the main road, and the road opens.*

{{c10_car_hole}}
{{c10_car_names}}
{{c10_car_wreck}}
**WHAT IT GAVE YOU:** no run from the thing under the road, the bags of food and water, and Sarah, who sat down for a while, does not collapse later. The car is gone for good.

### If it does not
*On the long street behind the store the ground begins to lift behind you.*

{{c10_ground}}
**DANGER:** it follows your steps. Walk or stand and a tentacle comes up under you; run straight on and it comes up in front. The road always lifts first: swerve. At no health you retry from the start of the street.

{{c10_ground_after}}
*A dead sedan gives a battery and some water. The road is blocked; you go round behind a building. Something follows a long way behind in the fog.*

{{c10_followed}}
*A Skitter comes out between the houses ahead, stops in the middle of the road, and turns its head.* **DANGER:** *it comes straight at you: click it off.*

{{c10_skitter_off}}
*Sarah cannot go on (if you walked).*

**CHOICE:** stop for an hour (it costs a water or food; she walks better) or keep moving (she stays exhausted). *She does not die either way.*

*The old mill-worker's house. "Nobody here." Something shifts right over your head. You turn and look up, and it lets go of the ceiling, on to you.* **DANGER:** *click it off before it bites. It dies in the corner by the door.*

{{c10_ceiling}}
*Now it is empty. It will be your shelter for four chapters.*

{{c10_refuge_alive}}

*You rest. A few hours later it is your turn at the window, beside Marcus (Eddie, if Marcus is dead).*

{{c10_watch_quiet}}
*Something puts a foot down, far off. The panes hum. Then again.*

{{c10_watch_felt}}
*The Colossus is crossing the fields: three legs in the mist. Its light comes over the yard, in through the window and along the floor to your shoes, and stops.*

{{c10_watch_still}}
*It moves on.*

{{c10_watch_after}}

---

# ACT FOUR - NOAH, AND WHAT IS UNDERNEATH

## Chapter 12. The Farm Road
**Morning. The fields west of town.**

{{c11_wake_alive}}
*A cold camp: a child's jacket, two sets of footprints, one small and one large, and a note from a stranger: "An old man and a kid came through yesterday."*

{{c11_campsite_alive}}
*An empty farmhouse. On the bed upstairs: "Dad, if you find this, I'm okay. I'm going to the farmhouse farther down the road. Please don't come after dark."*

{{c11_message_alive}}
*Something brushes along the front of the house. You go to the front door and wipe its filthy pane to look out. What is dark behind it is a Hound's face, breathing on the glass. It puts its head on one side, and comes through.*

{{c11_pane}}
**DANGER:** it has your sleeve. Tear loose (click) or lose health.

*Claws on the glass at the front. Everybody backs away from the window. Then the back door behind you blows open on its chain, and a Hound has its head and a shoulder in the gap. It pulls out, and you hear it run round the house.*

**DANGER:** you get to the front door before it; you lead everyone out of the front and across the field. Its bites hurt; at zero you retry.

*Far off, a lamp in a window. A shape passes behind it.*

{{c11_light_alive}}

## Chapter 13. The Truth Beneath Greyhaven

### Part one: Noah
**The mill house, before dawn.**

{{c12_ribbon_alive}}
**CHOICE - who goes:** Marcus, Eddie and you, or just Marcus and you. *Without Marcus: Eddie and you, or alone.*

*You cross the field at first light, post to chalked post. Something moves in the grass beside you, stops when you stop, and leaps: you are on your back with a Skitter on your chest, and click it off. Too slow and it bites (it cannot kill). Then it is gone into the fog. A Hound circles the house.*

**DANGER:** if it gets you, everyone falls back together to the last post and waits for the gap.

*At the last post Marcus stays down and waits. You go on, up the steps, and stand close at the door. Three short, one long.*

{{c12_knock_answered}}
{{c12_noah_ask}}
{{c12_noah_ask_alive}}
{{c12_noah_test}}
**CHOICE:** a wrong answer gets a "Nope" and one more try. **Wrong twice, and the Hound has heard you:** it is up the steps and on you; hurt, you get away from the porch and have to come back. The right one: the color, or the keychain.

{{c12_noah_keychain}}
{{c12_noah_open}}
*The door opens. Far off something answers, and the Hound runs to it and does not come back. You go in.*

{{c12_noah_in}}
*Marcus comes running from the post, up the steps and in. Noah shuts the door; you talk in his living room.*

{{c12_reunion_alive}}
{{c12_noah_why}}
{{c12_noah_account}}
*Without Marcus, Noah asks where his father is, and you choose what to tell him:*

{{c12_bereave}}
*He gives you the farmer's journal: the fog has come before, the old men had a mark, "they never went down, they went across". The farmer left for fuel and never came back.*

*Weight on the roof, over your heads. Then again, further along.*

{{c12_noah_roof}}
*You open the door yourself. Five of them circle over the house.*

{{c12_run}}
**DANGER - the run home:** on the open ground you all sprint, and they stoop on you one after another: LEFT, RIGHT or DOWN, in time, or their claws have you. Half way one takes Noah by the shoulders and you hold on to him.

{{c12_noah_caught}}
{{c12_noah_free}}
*Too many wounds and you begin again in Noah's house. Noah himself is never taken.*

*The front door is shut behind you all, and stays shut until you set out again.*

{{c12_arrive_alive}}
{{c12_below_why}}

### Part two: the station
{{c12_symbol}}
*You and Eddie (or another) cross the road to the maintenance station. A dead radio, an inspection report, a log.*

{{c12_clue_log}}
*The fuse hangs in a locker in the stores. You fit it, and set the three breakers until every line is fed. The lights come on, and something below moves. Down the ramp the lamps and your torch die; at every flicker a Skitter stands nearer, and nobody has seen it move, until it is in your face (**DANGER:** get it off). Tunnels, and behind the concrete, a chamber of far older stone with the symbol cut into it again and again.*

{{c12_chamber}}
*You take the records. Skitters pour out of the vent.*

**DANGER:** a Skitter chases you up to the access door. Each hit costs health; at zero you retry.

*The door shuts on it. Then a sound from far below that is not a Skitter.*

{{c12_below}}
**CHOICE:** take the supplies from the cabinet, or leave now.

{{c12_map}}

## Chapter 14. Into the Veil
**The next day. The mill house, round the map; then the abandoned district.**

{{c13_road}}
**CHOICE - who comes with you:** Eddie, Ruth, Sarah or Marcus, if fit. *They speak all the lines below.*

*Thick mist: stay in it and it gets into your head, with muffled sound and false noises. It never takes health. The same broken street sign, twice.*

{{c13_sign}}
*Your partner stays behind for a moment. Up the street they stand in the mist with their back to you, and do not answer. Then they call, from behind you. The thing in front turns round: a body, and a Skitter holding it by the chest. It lets go of it and is on you. Afterwards nobody lies there.*

{{c13_boot}}
{{c13_ahead}}
{{c13_mist_call}}
{{c13_mist_behind}}
{{c13_mist_after}}
**DANGER:** a Skitter patrols the street. Crouch past it, or it hits you.

*A checkpoint. You take the crank from the locker in the guard office, and the Skitter in the street goes off after something else. You wind the gate open by hand. Something scrapes behind the collapsed shed at the far end of the yard.*

{{c13_hide}}
*You have a few seconds to get behind the rubble; too slow, and you are pulled down, with one mistake used up already. Then the Shellcrawler comes round the shed and across the yard, and goes by.*

{{c13_crab}}
{{c13_cover_Eddie}}
**DANGER:** it hunts by sound. You go bent double from wreck to wreck, each time it turns away. The first sound you make, it comes and listens, and goes. The second, it has you, and you begin again at the first car. At the end, the stairs, where it cannot follow.

*Its claws hammer on the hatch overhead.*

{{c13_voice_react}}
*A sealed stone doorway. You turn the hoist wheel until the chain has the weight, and the two of you heave the girder off it. It opens. The mist moves toward it, then out. Something vast shifts in the dark, and the roof comes down: on the way you came by, and on the one with you, almost at the hole in the wall. A long limb feels its way in through the doorway.*

{{c13_shadow}}
{{c13_trapped}}

**CHOICE:**
- **Lift the timber off them.** *You lose some supplies. They remember it.*
- **Save the rubbing first.** *More comes down on them before you lift it. They are hurt, and trust you less. The rubbing explains more in the finale.*

*Through the broken wall, up the red ladder, out of a manhole in the yard. The Shellcrawler has been waiting.*

{{c13_home_run}}
**DANGER:** it runs you down the whole street and throws a car over your heads. Keep running and it only just does not reach you; two or three blows are death, and you retry at the manhole.

*At the main road, heavy steps in the fog. It stops, and backs away.*

{{c13_home_stopped}}
{{c13_return}}
*Late that night the others sleep. The two of you stand at the window. The mist is closer.*

{{c13_night}}

---

# ACT FIVE - THE LAST SHELTER

## Chapter 15. The Last Shelter
**The mill house. A deep vibration wakes you.**

{{c14_wake_noah}}
*Three Skitters come out of the mist at the end of the yard and go by, a few metres off. The last one stops and looks in.*

{{c14_window}}
*It has seen you. It comes over the yard and throws itself at the pane.* **DANGER:** *hold the window until it drops off; too slow and it cuts you (it cannot kill).*

{{c14_window_hit}}
{{c14_meeting}}
{{c14_noah_log}}
*You prepare: count supplies (short of them, there is one last run outside), board the front door, window and back door, clear the way out at the back. You can talk to everyone. Marcus, if his son is home:*

{{c14_calm_Marcus_noah}}
*Then you keep watch.*

**DANGER:** Skitters at the window: brace it. Hounds at the weakest door: it breaks and one gets Sarah.

- **You heave the table across in ten seconds:** she is saved.
- **You do not:** she is badly hurt. Nobody dies here, you included.

*The Shellcrawler blocks the front. Out the back, over the field, in the mist. Marcus (or Ruth) is caught at the fence as things close in.*

{{c14_trapped_Marcus_noah}}

**CHOICE:**
- **Go back.** *It costs you health, never your life. They come with you.*
- **Keep moving.** *They are never seen again. And if it was Marcus, his son is beside you:*

{{c14_left_noah}}
*From the field you watch the house disappear into the mist.*

{{c14_back}}

## Chapter 16. What Remains
**The old maintenance station. A few hours later. Whoever is left.**

{{c15_open}}
*If you left Marcus at the fence:*

{{c15_noah_left}}
*You share what food there is and talk to each of them; what they say depends on trust, wounds, the door and the fence.*

{{c15_why_below}}
{{c15_plan}}
*The road west. The Colossus crosses the fields.*

{{c15_colossus}}
**DANGER:** move while it walks, take cover while it looks. Seen in the open you have three seconds to reach cover; then you are thrown back to the last cover, hurt. Stand still too long anywhere out here and it comes for you: that is death, and a retry.

*The district. A Skitter on the roofs, a Hound far behind. The passage, a gap in the rubble, the open doorway, and beyond it the great chamber.*

{{c15_reveal}}
*Two levers and a seal wheel. A shadow moves behind the stone and the roof starts to fall.*

{{c15_two_ways}}

**THE LAST CHOICE:**

**A - Leave Greyhaven.** *Everyone runs for the service tunnel and out.*

{{c15_end_a}}
*With father and son both alive:*

{{c15_end_a_noah_alive}}
*"Behind them, the mist reached a little farther every night."*

**B - Seal the chamber.** *You work both levers under falling stone, then run.*

{{c15_end_b}}
{{c15_end_b_next}}
*"Over Greyhaven the mist thinned. Not gone. Quieter."*

**C - Send the survivors ahead.** *You hold the passage.*

{{c15_stay_Eddie}}
{{c15_knock}}
{{c15_end_c}}
{{c15_end_c_noah}}
*"Below Greyhaven, something waits behind the stone. Something else waits with it."*

*Then a line for each person: who made it out, how hurt, how they felt about you, who was last seen at the fence. Credits. You can replay the last choice.*

---

# PART 2 - WHAT DID NOT MAKE SENSE

## Fixed: attacks and consequences
1. **Ch 13:** the Hound could attack and reset you while you spoke to Noah, and Marcus appeared from nowhere. The whole scene was rebuilt.
2. **Every chapter:** the same could happen elsewhere. The street tentacles, the car Skitters and the pack (Ch 8), the Hound at the breach (Ch 9), the tunnel Skitter (Ch 13), the district Skitter and the Shellcrawler (Ch 14), the Colossus's look, the mist pocket and the falling stone (Ch 16), and the Grimtalon dive did not check whether a scene was holding you. Now they all do.
3. **Ch 15 and 16:** going back at the fence, losing the struggle for Sarah, or being thrown back by the Colossus could kill you during a black screen. They now hurt but cannot kill.
4. **Ch 10 and 11:** Marcus had a Hound on his leg, then walked away perfectly well. He limps now.

## Fixed: people who knew the wrong thing
5. **Ch 14, 15, 16:** with Noah safe in the same room, Marcus still said "Noah's still out there", "I think of Noah out in it" and "Find Noah!". New lines for a father whose son is home.
6. **Ch 15 and 16:** you could leave Marcus to die in front of Noah and Noah never mentioned it. He does now: at the fence, at the station, and in ending A.
7. **Ch 10:** if you chose to leave Marcus, everyone behaved as if he had just been unlucky. Eddie now asks you where he is.
8. **Ch 10:** right after David was dragged off, Marcus said "All of us" made it. David is now named.
9. **Ch 9:** Ruth, Sarah and David were simply in the store, even after you left them behind. They now come to the doors, and you let them in or turn them away; turned away, the rest of the story goes on without them.
10. **Ch 9:** David was "she" and "her" in seven lines and two prompts. In Ch 6 you told the store's own clerk that "there's a supermarket nearby". He now says who he is.
11. **Ch 16:** people left behind at the fence could still speak in the last scenes. Their lines go to someone who is there.
12. **Ch 15:** Eddie thanked you for saving him in the passage even when it was someone else you saved.
13. **Ch 14:** Ruth asked what happened in the passage even when she had been there with you.
14. **Ch 10 and 11:** Ruth and Sarah walked into the meeting house at the end of Chapter 10 even after you had turned them away, and the objective still said "Decide what to do for Sarah". Neither happens any more. With only Eddie left, nobody says "everyone" to him.

## Fixed: plot holes
14. **Ch 5:** after standing face to face with a Skitter, Marcus said it was "too big for a dog".
15. **Ch 8:** "Someone told me about a car": there was nobody who could have. Marcus went out alone and lost his nerve.
16. **Ch 12 and 13:** three stories of how Noah met the farmer (a stranger saw him alone, he came to the farmer's fence, he was found at the bus stop). It is the bus stop everywhere.
17. **Ch 13:** you said "under the station, then under the district" before anyone had found the map or the district.
18. **Ch 12 to 13:** they looked at the farmhouse light, then were suddenly back at the mill house. They now say they are going back.
19. **Ch 15:** "It's Friday" was wrong by the game's own days.
20. **Ending:** Noah carried "his father's backpack". It is his own; his father bought it.
21. **The cashier** ran into the fog in Chapter 3 and nobody mentioned her again. Her badge lies at the old camp in the woods, and what became of her is in the hunting cabin (optional, Chapters 6 to 9).
22. **The farmer** never came back and it was left open. In Chapter 14 his lamp, his cap and the full can stand in the second gallery, under the mark he showed Noah.

## Your call
- **A. Sarah and David in Ch 9 and 10.** David always dies in Chapter 10, even if you saved him in Chapter 9. Saving him buys one day. It is sad on purpose or it is unfair; a version where he survives is possible, but he would need lines in six more chapters.
- **B. "First light. Together."** In Ch 5 they promise Marcus to look for Noah in the morning. In Ch 6 you go for food with Eddie, and Marcus only says "I know". Marcus could come along, or object.
- **D. The voice.** It is heard in Ch 7 and copies a friend in Ch 14, and now it is clear what does it in Chapter 7: the Hound itself. What copies the friend in Chapter 14 is not shown.
- **F. Nobody you leave can turn up again.** Whoever is left at the fence is "not known". That is the one loose end the ending admits to.
