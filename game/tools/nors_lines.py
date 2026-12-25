#!/usr/bin/env python3
"""THE VEIL - the lines for a game in which some people were not taken in (game/world/who.gd): the talks at the doors, and "<id>_nors" = the same scene without Ruth and Sarah.
Edit here, then: python3 game/tools/nors_lines.py && python3 game/tools/check_story.py      ("Speaker: text", "" = the player; "~Speaker" = only a voice in the mist)"""
import json, os
P = os.path.join(os.path.dirname(__file__), '..', 'data', 'dialogue.json')
L = {
# ---- at the doors
'door_knock': ["Marcus: Listen. ...Somebody's at the doors.", "Eddie: Those things don't knock. Do they?"],
'door_again': ["Marcus: They're still out there. Come and look."],
'door_david_told': ["Survivor: It's me. David, from the house. You said you were open.", "Eddie: He came. He actually came.", "Survivor: They were on the roofs all night. I ran from car to car. Please. It's my store."],
'door_david_left': ["Survivor: You left me on that porch.", "Eddie: That's him. The guy from next door. David.", "Survivor: I didn't come to argue. I've got nowhere else, and something's been behind me since the corner. Please. I work here."],
'door_david_new': ["Survivor: Hello? I can see your light. I work here. I'm David, I'm on the registers.", "Survivor: I've been hiding down the street since it started. Please. It's my store."],
'door_david_in': ["Survivor: Thank you. Oh God. Thank you.", "Marcus: Sit down before you fall down. You're all right now."],
'door_david_no': [": We can't take anyone else.", "Survivor: I've got a key to this door on my belt. It doesn't even lock any more.", "Survivor: ...Leave the lights on, then. So I can see where I'm not going."],
'door_david_after': ["Marcus: That was a man, not a delivery.", "Eddie: Maybe he finds somewhere else.", "Marcus: Where, Eddie?"],
'door_rs_told': ["Sarah: Hello? It's us. From the bungalow.", "Ruth: You gave us directions. We waited for it to get light. It never got light.", "Sarah: So we followed the road, like you said. We just kept walking.", "Eddie: Ruth and Sarah. They made it."],
'door_rs_left': ["Ruth: You said you couldn't be responsible for us. Fine. I'm not asking for me.", "Sarah: Ruth, don't.", "Ruth: They got into the house last night. She hasn't slept in two days. Let her in, and I'll stay out here if I have to."],
'door_rs_in': ["Sarah: Thank you. Really. Thank you.", "Ruth: So you meant it.", "Marcus: Come and sit. There's water."],
'door_rs_in_left': ["Sarah: Thank you.", "Ruth: I'll remember both. The no, and the yes.", "Marcus: Come and sit. There's water."],
'door_rs_no': [": We can't take anyone else.", "Sarah: But you said... you told us the way.", "Ruth: Come on, Sarah. Don't look at them. Come on."],
'door_rs_no_left': [": We can't take anyone else.", "Sarah: Okay. ...Okay.", "Ruth: Take my hand, Sarah. Don't look back at them."],
'door_rs_after': ["Marcus: Two people. We have a whole store, and we sent two people back out into that.", "Eddie: We barely have enough for three.", "Marcus: Don't. Don't make it sound like arithmetic."],
'c7_david_home_asked': ["Survivor: You opened the door. I won't forget that.", "Survivor: If something ever gets in here, it'll be from the back. Those doors never shut right."],
'c6_david_home_asked': ["Survivor: Heading out again? I'd come, but my legs still think they're running.", ": Somebody has to watch the place.", "Survivor: I can do that. Watching this place is most of what they paid me for."],
# ---- what the mist does with the ones who were turned away
'c8_david_voice': ["~Survivor: Hey. Hey! It's David. Round the back. Let me in!", "Eddie: That's him. That's David!", "Marcus: That's his voice. Listen to it. He's not out of breath."],
'c8_david_voice_2': ["~Survivor: It's my store. It's my store. It's my store."],
'c10_rs_voice': ["~Sarah: Wait! Wait for us!", "Eddie: That's Sarah. That's Sarah, from the doors!", "~Sarah: You said there was room. Please. Ruth fell."],
'c10_rs_voice_left': ["~Sarah: Wait! Please, wait!", "Eddie: That's the girl. From the doors. That's Sarah.", "~Sarah: We're right here. Ruth fell. Please."],
'c10_rs_go': [": Sarah? Keep talking! I'm coming!"],
'c10_rs_found': ["Eddie: Get it off! ...That was her voice. It had her VOICE.", ": Her bag's here. Nobody's here.", "Eddie: How long has it been carrying that around?"],
'c10_rs_walk': [": Keep walking. That's not her.", "Eddie: How do you know?", ": Because she'd have stopped asking."],
'c10_rs_walk_2': ["~Sarah: There was room. There was room. There was room."],
# ---- Chapter 9 without them: it is Eddie the Hound gets
'c8_power_fail': ["Eddie: Oh, that's not good.", ": What happened?", "Eddie: Backup power. It's giving up.", "Marcus: We can't stay here in complete darkness.", "Eddie: There's a maintenance panel near the storage area."],
'c8_impact': ["Eddie: What was that?", "Marcus: Everybody away from the door.", "Eddie: Please tell me that's the wind.", ": Get back."],
'c8_treated': ["Eddie: Okay. Okay, I can move my fingers. All of them. I counted.", ": Try not to move.", "Marcus: You got to him in time."],
'c8_untreated': ["Marcus: He needs medicine.", ": We don't have any?", "Marcus: Not enough.", "Eddie: It's fine. It's just an arm. I have another one."],
'c8_aftermath': ["Eddie: We can't keep doing this.", ": Doing what?", "Eddie: Waiting for the next thing to come through the door.", "Marcus: He's right. We need another place.", ": Somewhere outside town?", "Marcus: Maybe. Noah's note mentioned the farms.", "Eddie: We don't even know if the roads are open.", ": Then that's what we need to figure out. We make sure these doors hold one more night."],
'c8_sarah_bitten': ["Eddie: AAH! It's got my arm - get it OFF me!"],
'c8_rescue_go': [": Eddie!"],
'c8_rescue_lost': ["Eddie: My arm - oh God, my arm...", "Marcus: The shelves! Block the door, now!"],
'c8_cashier_saved': ["Survivor: You pulled me out... I thought that was it.", "Marcus: Get him back from the door - EDDIE, NO, get away from there!"],
'c8_cashier_lost': ["Marcus: He's gone. We were so close to him.", "Eddie: Don't. Not now. Watch the door."],
'c8_cashier_abandoned': ["Marcus: You just stood there. He was screaming and you just stood there.", "Eddie: Marcus. It's on us all. Eyes on the door."],
'c8_after_saved': ["Marcus: He would be dead if you had waited one more second.", "Eddie: And my arm paid for it. But we're all still here."],
'c8_after_lost': ["Eddie: He was alive a minute ago. I keep seeing his hand.", "Marcus: You tried. Nobody here thinks you didn't."],
'c8_after_abandoned': ["Eddie: Nobody is going to say it, so I will. He didn't have to die.", "Marcus: Not now, Eddie."],
'c8_after_alone': ["Marcus: There were three of us to hold that door. Three.", "Eddie: Say it. We turned people away, and tonight we could have used them.", "Marcus: I didn't say anything."],
'c8_after_alone_rs': ["Eddie: It did his voice. How does it know his voice?", "Marcus: It heard him. Out there. After we shut the door."],
# ---- Chapter 10
'c9_decision': ["Marcus: We need to make a decision.", ": About leaving?", "Marcus: About surviving.", "Eddie: Those doors aren't going to hold another night.", ": Then we need a way out.", "Marcus: The roads toward the farms. That's our best chance.", "Eddie: Assuming there's still a road.", ": We won't know until we try."],
'c9_warning': ["Eddie: There's something outside.", ": Where?", "Eddie: Everywhere.", "Marcus: Get away from the windows."],
'c9_outside_b': ["Eddie: We need to keep moving.", ": Toward the farms.", "Eddie: Through all that?", ": We don't have another choice."],
'c9_outside_lost': ["Eddie: Marcus... He was right behind us..."],
'c9_outside_lost_david': ["Eddie: Marcus. David. They were right behind us..."],
'c9_outside_left': ["Eddie: Marcus was right next to you. Where is he?", ": ...I couldn't."],
'c9_outside_left_david': ["Eddie: David's gone. And Marcus was right next to you. Where is he?", ": ...I couldn't."],
'c9_outside_alone': ["Eddie: So it's you and me. ...We had a whole store.", ": I know."],
'c9_front_assault': ["Marcus: Three of them! The glass will not hold! The back door - the shelves are on it!", "Marcus: You and me, that end - we PULL!", "Marcus: Eddie, stay behind us!"],
'c9_pass_through': ["Marcus: It's open - GO! Eddie, out the back!", "Eddie: Going! I'm going!"],
'c9_prep_eddie_serious': ["Eddie: Arm's no good. I can carry with the other one. Don't slow down for me.", ": We're not leaving anyone."],
'c9_prep_eddie_stable': ["Eddie: The arm's fine. It's an arm. I've got what I can carry. It's not much."],
# ---- Chapter 11
'c10_plan_alive': ["Eddie: So... what's the plan?", ": We keep moving.", "Eddie: That was the plan five minutes ago.", ": We need somewhere safe before it gets dark. The farms are outside town.", "Marcus: Noah could be out there. I'm not turning back.", "Eddie: Then we should go before something finds us."],
'c10_plan_lost': ["Eddie: So... what's the plan?", ": We keep moving.", "Eddie: That was the plan five minutes ago. When there were more of us.", ": We need somewhere safe before it gets dark. Noah's note pointed at the farms.", ": We follow it - for Marcus.", "Eddie: Yeah. For Marcus."],
'c10_car': ["Eddie: Please tell me it starts.", ": Not happening.", "Eddie: I really miss cars that work. Anything useful?", ": A few supplies. That's it."],
'c10_followed': ["Eddie: Did you see that?", ": Keep walking.", "Eddie: That's not a very comforting answer."],
'c10_outskirts': ["Eddie: I think we're actually getting out.", ": Don't say that yet.", "Eddie: There's something ahead. A building?", ": Let's check it."],
'c10_refuge_alive': ["Marcus: We can stay here for a few hours.", "Eddie: A few hours sounds amazing.", ": We'll take turns watching the door.", "Marcus: Tomorrow, we keep looking for Noah.", ": We will."],
'c10_refuge_lost': ["Eddie: Big house for two people.", ": We can stay a few hours. We'll take turns watching the door.", "Eddie: Turns. Me, you, me, you. Got it.", ": At first light, we keep heading for the farms."],
'c10_ground_after': ["Eddie: Has it gone?", ": Under. It's gone under. Don't stamp your feet."],
'c10_car_idea': ["Eddie: Okay, don't be mad. While you were catching your breath, I went back for the car.", ": You did what?", "Eddie: Pushed it. Downhill, lights off, not a sound. It's on the road behind the house.", "Eddie: It'll be loud. But it'll be fast.", ": Then nobody gets out until I say so."],
'c10_car_hole': ["Eddie: The road! Look at the ROAD!"],
'c10_car_names': ["Eddie: Hey. Hey! Are you there?", ": I'm here. I'm here."],
# ---- Chapter 12
'c11_wake_alive': ["Eddie: I was really hoping we'd wake up somewhere else.", ": We need to keep moving.", "Eddie: We're low on supplies. How much farther?", ": Hopefully not far.", "Marcus: Noah's out here somewhere. I know it.", ": Then let's find out where."],
'c11_wake_lost': ["Eddie: I was really hoping we'd wake up somewhere else.", ": We need to keep moving.", "Eddie: We're low on supplies. How much farther?", ": Hopefully not far. Noah's trail goes this way. We follow it - like Marcus would have."],
'c11_campsite_lost': ["Eddie: This could be Noah.", ": Then we're going the right way."],
'c11_field_alive': ["Marcus: Did something just move?", "Eddie: Please tell me that was a cow.", ": Stay close.", "Marcus: Keep going. We're almost there."],
'c11_field_lost': ["Eddie: Did something just move? Please tell me that was a cow.", ": Stay close."],
'c11_message_lost': [": Noah made it this far.", "Eddie: Then maybe he's still alive."],
'c11_attack': ["Eddie: Oh, come on. Not again! It's outside!", ": Away from the windows!", "Eddie: What do we do?", ": Get to the front door. Now!"],
'c11_light_alive': ["Eddie: Please tell me we're not going in there tonight.", ": Not yet.", "Marcus: Noah could be in that house.", ": Then we'll get there.", "Marcus: Tomorrow?", ": At first light. Back to the mill house for tonight."],
'c11_light_lost': ["Eddie: Please tell me we're not going in there tonight.", ": Not yet.", "Eddie: Do you think Noah's there?", ": There's only one way to find out. At first light. Back to the mill house for tonight."],
# ---- Chapter 13
'c12_ribbon_alive': ["Eddie: I took it off the fence post last night. I thought it was trash. It had a, uh, picture on it.", "Marcus: That's his handwriting. That's - 'knock three plus one.'", "Eddie: Three plus one what?", "Marcus: Three short, one long. It's how he asked to come in when he was little.", "Eddie: Or it's a trick.", "Marcus: A trick doesn't know the knock.", ": First light. We keep it."],
'c12_ribbon_lost': ["Eddie: I took it off the fence post last night. I thought it was trash. It had a picture on it.", ": 'Knock three plus one.' It's a code.", "Eddie: It's a kid's code. Then it's his.", ": Marcus would have been out the door already. We go."],
'c12_arrive_alive': ["Eddie: So this is Noah. Noah, this is... well, it's just us. Please don't be weird.", ": Eat first. Questions later."],
'c12_arrive_lost': ["Eddie: Noah, this is everybody. I'm everybody. Please don't be weird.", ": Eat first. Questions later."],
'c12_below_why': ["Noah: It was at the gate post three nights ago. Now it's at the road.", ": That's not a fog. That's a tide.", "Eddie: I would like to vote for a different metaphor.", "Eddie: Where does the old man's 'across' go?", ": I don't know. Under the old pump house, he wrote. And then across.", "Eddie: Under. Of course it's under."],
'c12_solo_marcus': ["Eddie: You're sure? Just you two? And I sit here on my own?", ": Every pair of boots out there is a noise. Hold the door for us."],
'c12_symbol': [": Noah's message. In the corner, in pencil - a symbol. I never noticed it.", "Eddie: Tell me I'm not the only one seeing that. It's on this map, too.", ": It's the same symbol. Where did you find this?", "Eddie: Old town records. Looks like some kind of maintenance station.", ": And what's underneath it?", "Eddie: That's the part I don't like."],
'c12_return': ["Eddie: So we found something underneath this town.", ": And whatever it is, I don't think it wants visitors."],
'c12_map': [": This is where the tunnels meet.", "Eddie: That part of town was abandoned years ago. So we're not going there, right?", ": ...", ": We need answers."],
# ---- Chapter 14
'c13_road': ["Eddie: You know what's weird? I've lived around here for years. I've never heard of this place.", ": Maybe that's why they took it off the maps.", "Eddie: And you want to go there.", ": Whatever's underneath Greyhaven, this road leads to it.", "Eddie: Great. The creepy road to the creepy place. Love that."],
'c13_return': [": We found the entrance.", "Eddie: And something down there knows we're looking."],
'c13_explain_help': [": When the doorway opened, the mist moved. Toward it - then out.", "Eddie: Then it's spreading."],
'c13_explain_evidence': [": When the doorway opened, the mist moved. I brought this back from it.", "Eddie: And what did it cost?"],
# ---- Chapter 15
'c14_wake': ["Eddie: You need to see this."],
'c14_window': ["Eddie: It wasn't this close yesterday. Something's changed.", ": It's coming this way."],
'c14_meeting': ["Eddie: We need to decide what we're doing. We can't just sit here and wait.", ": Then we prepare.", "Eddie: Prepare for what?"],
'c14_meeting_marcus': ["Eddie: We need to decide what we're doing. We can't just sit here and wait.", ": Then we prepare.", "Marcus: Prepare for what?"],
'c14_pack_enough': ["Eddie: There's enough for all of us. That's what you get for being so few."],
'c14_pack_short': ["Eddie: It's not even enough for us. We'll have to share what we've got."],
'c14_escape': ["Eddie: What if the doors don't hold?", ": Then we use the back way.", "Eddie: And if that doesn't work?", ": Then we improvise."],
'c14_skitter': ["Eddie: There's something outside!"],
'c14_hounds': [": Those things again!", "Eddie: I've got the door! It's not going to hold!"],
'c14_failing': ["Eddie: It's coming through!"],
'c14_impact': ["Eddie: What was that?!"],
'c14_after_saved': ["Eddie: That was too close. That was so close. I felt it breathe."],
'c14_after_hurt': ["Eddie: Aah... it's bad. Don't look at it. Just tie something round it."],
'c14_partner_Eddie': ["Eddie: Noah, you're with me. Back door, the ditch, the field edge. ...You lead. You know it better.", "Noah: I know the route. I drew it."],
'c14_end_Eddie': ["Eddie: That was the last safe place we had.", ": Then we find another way.", "Eddie: You and me and the kid. Sure. Where do we go?"],
# ---- Chapter 16
'c15_open': ["Eddie: So... that's it? No more supermarket. No more shelter. Nothing?", ": We're still alive.", "Eddie: Yeah. For now. We can't stay here.", ": I know."],
'c15_plan': [": The passage leads beyond the old district.", "Eddie: You think it's a way out?", ": Maybe.", "Eddie: And the other route?", ": Back toward whatever's underneath this place.", "Eddie: Of course it is."],
'c15_hound': ["Eddie: Behind us - on the road!"],
'c15_entrance': ["Eddie: This is it?", ": This is it.", "Eddie: I hate that we've gotten used to places like this."],
'c15_end_a': ["Eddie: We made it.", ": Yeah.", "Eddie: So... what now?", ": We keep going."],
'c15_end_c': ["Eddie: I'll wait. A little longer. You'd have waited for me.", "Eddie: ...Okay. Okay, I'm going. That's what you wanted."],
'c15_why_below': ["Eddie: We can't stay here. We can't go back.", "Noah: He said across. Not out. Across.", "Eddie: Across what?", "Noah: I don't know. He didn't either.", ": There's one place that has a door that opens both ways.", "Eddie: Ah. The creepy one."],
'c15_end_a_noah_lost': ["Noah: He didn't see it.", "Eddie: See what?", "Noah: The sky."],
'c15_end_a_noah_left': ["Noah: Dad would have counted us.", "Eddie: Counted?", "Noah: Everyone. Every time. So nobody got left."],
'c15_end_b_next': [": The map shows farms on this side.", "Eddie: People, maybe. If there are people, we open the door this time.", "Noah: The old man had a route to the next town. I know the first three turns."],
'c15_end_c_noah': ["Noah: They knocked back.", "Eddie: Who?", "Noah: Nobody."],
'sv_night_argue': ["Eddie: We can't keep going out into that.", "Marcus: And we can't sit here and starve either."],
}
NEW = ('door_', 'c14_partner_Eddie', 'c10_rs_', 'c8_david_voice', 'c8_after_alone', 'c9_outside_alone', 'c9_prep_eddie_', 'c14_end_Eddie', 'c7_david_home_asked', 'c6_david_home_asked')
d = json.load(open(P, encoding='utf-8'))
for k, v in L.items():
    if v is None:
        continue
    out = []
    for s in v:
        sp, t = s.split(': ', 1) if not s.startswith(': ') else ('', s[2:])
        ghost = sp.startswith('~')
        l = {"speaker": sp.lstrip('~'), "text": t, "time": round(max(1.8, 0.9 + len(t) * 0.055), 1)}
        if ghost:
            l["ghost"] = True
        out.append(l)
    key = k if k.startswith(NEW) else k + '_nors'
    if not k.startswith(NEW) and k not in d:
        raise SystemExit('no such talk: ' + k)
    d[key] = {"source": "game/tools/nors_lines.py", "lines": out}
json.dump(d, open(P, 'w', encoding='utf-8'), ensure_ascii=False, indent=1)
print('ok')
