class_name MindWords
extends RefCounted
## What Robin says, by situation. The lines are plain English here, but a cat understands only the words that it knows: line("...") writes those in CAPITALS (Voice speaks them clearly, all others become babble),
## heard("...") turns the rest into "blah" for the screen. learn("counter") teaches the cat one more word, and suddenly old lines make more sense.
## A line: [mood of the voice, when, words]. when: a always, s only while Robin is soft (much patience or much love), c only while Robin is cross. "Smokey" becomes the name of the cat.

const FIRST: Array[String] = ["no", "off", "down", "food", "dinner", "good", "cat", "kitty", "bad", "treat", "bath", "vet", "hey", "stop", "out", "fine", "claws", "wow"]
## A cat learns these by itself, one every day, in this order.
const LATER: Array[String] = ["sofa", "mug", "box", "tree", "come", "bed", "why", "vase", "counter", "door", "love", "mine", "mouse", "chicken", "sorry", "please", "again", "work", "curtain", "photo", "outside", "tuna", "christmas", "naughty"]

const LINES := {
	&"name": [["calm", "a", "Smokey?"], ["worried", "a", "Smokey... where are you?"], ["scold", "c", "Smokey!"], ["baby_talk", "s", "Smokeeey?"], ["worried", "a", "Smokey? What was that?"], ["scold", "c", "Smokey. I know that was you."], ["calm", "a", "Kitty? Hey, kitty?"]],
	&"stare": [["scold", "a", "Smokey..."], ["scold", "a", "Smokey. Don't. You. Dare."], ["worried", "a", "Smokey. No... no..."], ["calm", "s", "Hey. Smokey. We talked about this."], ["scold", "c", "Smokey... I can see you."]],
	&"stare_more": [["scold", "a", "No. No. Smokey. No."], ["worried", "a", "No, no, no, no. Good cat. Good, good cat."], ["scold", "c", "Smokey, stop. I mean it."], ["scold", "a", "Paw. Down."], ["sad", "s", "Please. That was a present from my mother."], ["scold", "a", "One... two..."]],
	&"spared": [["happy", "a", "Good cat. Good Smokey. Oh, thank you."], ["sigh", "a", "Good. Okay. My heart."], ["baby_talk", "s", "Who is a good kitty? You are."], ["calm", "c", "Good. Now walk away."], ["laugh", "s", "Ha! Good cat. I can't believe it."]],
	&"no": [["scold", "a", "No!"], ["scold", "a", "Smokey, no!"], ["scold", "c", "No. Bad cat. No."], ["angry", "c", "Stop it. Stop it right now."], ["scold", "a", "Hey! Hey, hey, hey!"], ["scold", "s", "No, sweetie. We don't do that."], ["scold", "c", "What did I say? No!"], ["worried", "a", "No, no, no, no, no!"]],
	&"off": [["scold", "a", "Smokey, off!"], ["scold", "a", "Off! Down! Not on the counter!"], ["scold", "c", "Down. Now. Off, off, off."], ["calm", "s", "Off you go. People eat here."], ["sigh", "a", "Off. Every day. Off."]],
	&"shoo": [["scold", "a", "Out! Go on, out, out!"], ["scold", "a", "Shoo! Off with you!"], ["angry", "c", "Go. Away. Smokey."], ["laugh", "s", "Go on, you little monster. Out."], ["scold", "c", "Out! And think about it."]],
	&"broke": [["surprised", "a", "Smokey!"], ["sad", "a", "Oh no. Oh no, no, no. That was my favourite."], ["scold", "c", "Bad cat! Look at this! Look!"], ["sigh", "a", "And that is why we can't have nice things."], ["laugh", "s", "Well. It was ugly anyway."], ["sad", "s", "Grandmother is watching you, you know."], ["angry", "c", "That is the third one. This week."], ["worried", "a", "Stop! Don't walk there, your paws!"]],
	&"spilled": [["surprised", "a", "No! My coffee!"], ["sigh", "a", "Of course. Of course you did."], ["scold", "c", "Smokey! All over the floor!"], ["worried", "a", "Not on the rug, not on the rug..."], ["laugh", "s", "You could have just asked for some."], ["sigh", "a", "I only just cleaned that."]],
	&"fell": [["calm", "a", "Hey. That lives up there."], ["sigh", "a", "I put it up, you put it down. A fine system."], ["scold", "c", "Why? Why, Smokey?"], ["laugh", "s", "Gravity still works, yes."], ["surprised", "a", "What was that?"], ["busy", "a", "Leave it alone, please."]],
	&"found": [["surprised", "a", "What... happened here?"], ["scold", "c", "Who did this? No, don't tell me. Smokey!"], ["sigh", "a", "I leave the room for five minutes."], ["worried", "a", "Oh no. When did that happen?"], ["laugh", "s", "Aha. A clue."], ["scold", "a", "Smokey? Come here and explain this."], ["sad", "a", "Oh. Not that one."]],
	&"guilty": [["scold", "a", "You. Don't look at me like that."], ["calm", "a", "I suppose it was like this when you got here."], ["laugh", "s", "That face. You are so guilty."], ["scold", "c", "Bad cat. Very bad cat."], ["sigh", "a", "And you are sitting right next to it. Good."]],
	&"innocent": [["calm", "a", "Hm. Nobody here. Interesting."], ["worried", "a", "There is only one other person in this house."], ["scold", "c", "I will find you, Smokey."], ["sigh", "a", "Fine. The wind did it."]],
	&"tree_down": [["surprised", "a", "The tree! Smokey! The tree!"], ["scold", "c", "Smokey! That is it! No more Christmas!"], ["laugh", "s", "Oh my... you actually did it."], ["sad", "a", "It took me four hours. Four."]],
	&"tree_up": [["busy", "a", "Come on, up. Up you go."], ["busy", "a", "Heavy... heavy... there."], ["laugh", "s", "Nobody saw that. The tree was always like this."]],
	&"tree_shake": [["worried", "a", "Get out of the tree! Smokey! Down!"], ["scold", "a", "Down! Down, down, down!"], ["laugh", "s", "There is a cat in my tree. Again."]],
	&"flood": [["surprised", "a", "Water! Why is there water?"], ["worried", "a", "No, no, the floor, the floor!"], ["scold", "c", "Smokey! This is not a bath!"]],
	&"tap": [["calm", "a", "Did I leave that on? No. I did not."], ["sigh", "a", "You have a bowl. A full bowl."], ["laugh", "s", "Clever kitty. Too clever."]],
	&"tv": [["surprised", "a", "Who turned that on?"], ["laugh", "s", "Are the birds good today, Smokey?"], ["calm", "a", "No more birds. Off."]],
	&"record": [["scold", "a", "Not the record! Paws off!"], ["sigh", "a", "That one was from nineteen seventy-two."], ["laugh", "s", "Thank you, DJ kitty."]],
	&"piano": [["laugh", "s", "Bravo! Encore!"], ["sigh", "a", "I am trying to think here."], ["scold", "c", "Smokey, off the piano!"], ["happy", "s", "You are getting better, you know."]],
	&"typing": [["worried", "a", "No, no, off the keyboard!"], ["surprised", "a", "What did you write? To whom?"], ["laugh", "s", "My boss will love that. Good cat."], ["scold", "c", "Off! I had not saved that!"]],
	&"letter": [["surprised", "a", "You sent it? You sent it!"], ["sad", "a", "Dear Mister Smith. J, j, j, j, k. Kind regards."], ["laugh", "s", "It was better than mine, actually."]],
	&"scratch": [["scold", "a", "Not the sofa! Off!"], ["scold", "c", "Claws! Stop it!"], ["sigh", "a", "You have a post. You have two posts."], ["calm", "s", "Smokey. The post. It is right there."]],
	&"curtain": [["scold", "a", "Down from there! Down!"], ["sigh", "a", "And up goes the curtain. Again."], ["laugh", "s", "Tarzan. I live with Tarzan."]],
	&"paper": [["surprised", "a", "The whole roll? The whole roll."], ["laugh", "s", "It looks like snow in here, kitty."], ["sigh", "c", "I needed that, Smokey."]],
	&"opened": [["calm", "a", "Who opened that? Hm?"], ["scold", "c", "Out of the cupboard. Out."], ["laugh", "s", "Little burglar."]],
	&"drank": [["scold", "a", "Hey! That is mine!"], ["sigh", "a", "I was going to drink that."], ["laugh", "s", "Do you want sugar with it?"]],
	&"robot": [["calm", "a", "Poor thing. What did you eat? A sock."], ["sigh", "a", "Smokey, is this your sock?"], ["laugh", "s", "Nobody likes to be ridden all day, you know."]],
	&"slip": [["calm", "a", "I am FINE."], ["calm", "a", "I am fine. This is fine."], ["sigh", "a", "The floor is still there. Good."], ["sigh", "c", "That was my good trousers."], ["worried", "a", "Did anybody... no? Good."], ["laugh", "s", "Ten out of ten, Smokey? No? Nine?"], ["sigh", "a", "I wanted to sit down anyway."]],
	&"slip_again": [["sigh", "a", "Again. AGAIN."], ["calm", "c", "Again, Smokey. Again."], ["sigh", "a", "I live down here now."], ["calm", "a", "Hello, floor."], ["laugh", "s", "I should wear a helmet in this house."]],
	&"slip_seen": [["calm", "a", "You saw nothing."], ["scold", "c", "This was you. I know it was you."], ["sigh", "a", "Are you comfortable? Good. Good."], ["laugh", "s", "Enjoying the show, Smokey?"], ["calm", "a", "Don't. Look. At me."]],
	&"slip_laugh": [["laugh", "a", "Okay. Okay, that was good."], ["laugh", "a", "I hope somebody filmed that, kitty."], ["laugh", "a", "You little monster. Come here."]],
	&"slip_saved": [["calm", "a", "I meant to do that."], ["worried", "a", "Whoa. Whoa. Okay."], ["calm", "a", "Nobody saw that."], ["laugh", "s", "Ha! Still got it."], ["sigh", "c", "One day this cat will kill me."]],
	&"hey": [["scold", "a", "HEY!"], ["surprised", "a", "Hey! What... hey!"], ["scold", "c", "Hey! Stop throwing things!"]],
	&"claws": [["surprised", "a", "Ow. Claws. CLAWS."], ["worried", "a", "Ow, ow, ow. I am not a tree."], ["laugh", "s", "Ow! Smokey, no, not the leg!"], ["sigh", "a", "Ow. These trousers were new."]],
	&"on_head": [["worried", "a", "What... no. No, no, no. I can't see!"], ["surprised", "a", "Who turned off the light?"], ["laugh", "s", "Is that a tail? Smokey, is that your tail?"], ["worried", "a", "I have a cat on my head."]],
	&"blind": [["worried", "a", "Where am I? Is this the kitchen?"], ["worried", "a", "Left? Left. Okay, left."], ["laugh", "s", "Oh no. Oh no, no, no."], ["worried", "a", "Smokey! That is my eye!"], ["busy", "a", "Easy... easy... what was that?"]],
	&"head_off": [["sigh", "a", "Down. Off you go, driver."], ["laugh", "s", "End of the line. Everybody out."], ["calm", "a", "We never talk about this."]],
	&"bonk": [["surprised", "a", "Ow. Door."], ["calm", "a", "Sorry. Oh. It is a wall."], ["surprised", "a", "Who put that here?"]],
	&"wow": [["surprised", "a", "Wow!"], ["happy", "a", "Did you... did you see that?"], ["laugh", "s", "What was that, Smokey?"], ["surprised", "a", "Cats can do that?"]],
	&"applause": [["happy", "a", "Bravo! Bravo, Smokey!"], ["laugh", "a", "Again! Do that again!"], ["happy", "s", "That is my cat! That is my good cat!"], ["surprised", "a", "Nobody will believe me."]],
	&"legend": [["laugh", "a", "YES! Yes! What a cat!"], ["surprised", "a", "Impossible! That is impossible!"], ["happy", "a", "You are a legend, Smokey! A legend!"]],
	&"chase": [["scold", "a", "Hey! Stop! Come back with that!"], ["surprised", "a", "No! That is mine! Smokey!"], ["scold", "c", "Bad cat! Drop it! DROP it!"]],
	&"chase_on": [["scold", "a", "Stop! Stop, stop, stop!"], ["worried", "a", "Not under the sofa. Not under the sofa!"], ["scold", "a", "Smokey! Come here!"], ["laugh", "s", "You can't eat all of that!"]],
	&"chase_off": [["sigh", "a", "Fine... keep it... I need... a moment."], ["sigh", "a", "Okay. You win. I am... too old."], ["laugh", "s", "How... are you... so fast?"]],
	&"chase_won": [["happy", "a", "Ha! Got it. Thank you."], ["busy", "a", "Mine. And now nobody wants to eat it."], ["sigh", "a", "It has teeth in it. Lovely."]],
	&"resign": [["laugh", "a", "I give up. You win."], ["laugh", "s", "I can't even be angry. Look at you."], ["sigh", "a", "I should have got a fish."], ["laugh", "a", "Nobody will believe me."], ["sigh", "c", "I need a coffee. Or a new house."]],
	&"sigh": [["sigh", "a", "Every single day."], ["sigh", "c", "Smokey, Smokey, Smokey."], ["sigh", "a", "Right. The broom."], ["sigh", "a", "Okay. Deep breath."]],
	&"clean": [["busy", "a", "Let me see... under there too."], ["busy", "a", "Out of the way, kitty, there is glass."], ["busy", "c", "I am not your maid, you know."], ["busy", "s", "Clean, clean, clean. Good as new."]],
	&"put_back": [["busy", "a", "There. And it stays there."], ["calm", "a", "Back you go."], ["scold", "c", "And don't touch it again."], ["laugh", "s", "See you down there tomorrow."]],
	&"carry": [["calm", "a", "Come here, you."], ["scold", "c", "That's enough. You are going out."], ["baby_talk", "s", "Up we go. Oh, you are heavy."], ["sigh", "a", "Time out for you, Smokey."]],
	&"carry_put": [["scold", "c", "And stay there."], ["calm", "a", "Off you go. Be good."], ["baby_talk", "s", "There. This is your place."]],
	&"let_in": [["sigh", "a", "Fine. Come in. But be good."], ["calm", "a", "Are we friends again?"], ["baby_talk", "s", "Did you miss me, kitty?"]],
	&"greet": [["happy", "a", "Hey, Smokey."], ["baby_talk", "s", "Hello, my little potato."], ["calm", "a", "Oh, hey, cat."], ["baby_talk", "s", "There is my good kitty!"], ["calm", "c", "You again."]],
	&"bath_fill": [["happy", "a", "Nice and warm. Now, where is my dirty little cat?"], ["whisper", "a", "Quiet now. The cat must not hear the water."]],
	&"bath_wash": [["baby_talk", "a", "I know, I know, I know. Nearly done. Good cat."], ["baby_talk", "a", "So brave! Behind the ears... so brave."]],
	&"bath_done": [["happy", "a", "There. Clean. Do not look at me like that."], ["baby_talk", "s", "You smell like a flower, Smokey."]],
	&"bath_run": [["laugh", "a", "Smokey! No! Not on the bed!"], ["surprised", "a", "Come back! You are wet! Smokey!"]],
	&"bath_off": [["sigh", "a", "Fine. Then I take the bath myself."], ["sigh", "a", "You win. Stay dirty."]],
	&"catch": [["baby_talk", "a", "Smokey! Come here, my sweet, sweet kitty..."], ["whisper", "a", "Easy... easy... good cat..."], ["calm", "a", "Come on. It is only a little bit terrible."], ["busy", "a", "No, no, no, stay, stay!"]],
	&"catch_lost": [["worried", "a", "Where... You were just here."], ["sigh", "a", "How can a cat be so flat?"], ["calm", "a", "I know that you are in here, Smokey."], ["laugh", "a", "I can see your tail. No. That is a sock."]],
	&"vet": [["whisper", "a", "Do not say the word. Do not even think the word. V, E, T."], ["calm", "a", "Look, Smokey! A nice box! You love a box."]],
	&"vet_off": [["phone", "a", "Hello, yes. We have to move the appointment. Again."], ["sigh", "a", "Too late now. They have given our time to a dog."]],
	&"vet_back": [["baby_talk", "a", "You were so good! Four people are in bandages, but you were so good."], ["calm", "a", "See? Healthy. Heavy, they said. But healthy."]],
	&"bake": [["happy", "a", "Butter, flour, an egg... and nobody helps me."], ["happy", "a", "Today we bake. And with we I mean me."]],
	&"bake_warn": [["scold", "a", "Smokey. This is hot. This is mine. No."], ["calm", "a", "I have counted them. I know how many there are."], ["calm", "a", "I turn around now. I trust you. I do not trust you."]],
	&"quiet": [["worried", "a", "It is too quiet."], ["calm", "a", "Smokey? What are you doing?"], ["worried", "a", "Where is the cat? I can not hear the cat."], ["whisper", "a", "Hm. No noise for a whole minute."], ["sigh", "c", "Quiet. That is never good."], ["calm", "s", "Smokey? Everything all right in there?"]],
	&"quiet_seen": [["calm", "a", "There you are. What was that face?"], ["calm", "a", "Good. No. Not good. What did you do?"], ["laugh", "s", "You look very innocent. Too innocent."], ["calm", "a", "I see you, cat."], ["scold", "c", "Whatever it is, do not do it."], ["happy", "s", "Just looking. Go on, be a cat."]],
	&"call_noise": [["phone", "a", "One moment, please. That was the cat."], ["phone", "a", "Sorry, can you hold on? Something just fell."], ["phone", "c", "Excuse me. I have to go and shout at a cat."]],
	&"answer": [["calm", "a", "What? What is it?"], ["baby_talk", "s", "Yes? Tell me everything."], ["calm", "a", "Is it food? It is always food."], ["sigh", "c", "Not now, Smokey."], ["happy", "s", "Meow to you too."], ["busy", "a", "In a minute, kitty."], ["calm", "a", "Dinner is at six. You know that."]],
	&"pet": [["baby_talk", "a", "Who is a good cat? Who is it?"], ["baby_talk", "a", "So soft. So, so soft."], ["baby_talk", "s", "I love you, you little disaster."], ["calm", "a", "There, behind the ear, yes?"], ["whisper", "s", "Good Smokey. Good, good Smokey."]],
	&"lap": [["whisper", "a", "Oh. Hello. Well, I can't move now."], ["whisper", "s", "Stay as long as you want."], ["whisper", "a", "Good kitty. My leg is asleep, but good kitty."]],
	&"lap_end": [["whisper", "a", "Smokey, I have to get up. Sorry."], ["whisper", "s", "I really, really have to get up now."]],
	&"photo": [["happy", "a", "Don't move, don't move..."], ["baby_talk", "s", "Look here, Smokey. Look. Perfect."], ["whisper", "a", "Nobody move. This is for the calendar."], ["laugh", "a", "Evidence."]],
	&"cute": [["baby_talk", "a", "Aww."], ["whisper", "a", "Oh, look at you."], ["baby_talk", "s", "Aww, kitty. My heart."]],
	&"gift": [["surprised", "a", "Oh! For me? A... thank you?"], ["baby_talk", "s", "You brought me something! Good cat!"], ["laugh", "a", "So that is where my socks go."]],
	&"play": [["happy", "a", "Do you want to play? Do you? Get it!"], ["happy", "a", "Look, Smokey, look! What is that?"], ["baby_talk", "s", "Where is it? Where is it? There!"]],
	&"play_end": [["happy", "a", "Good hunter. What a hunter."], ["laugh", "a", "Okay, okay. You win."], ["sigh", "a", "So you don't want it. Fine."]],
	&"zoom": [["laugh", "a", "There goes the horse."], ["surprised", "a", "Whoa! Slow down!"], ["laugh", "s", "Three in the afternoon. Right on time."]],
	&"treat": [["baby_talk", "a", "Who wants a treat? A treat!"], ["whisper", "s", "One treat. Don't tell the vet."]],
	&"feed_call": [["happy", "a", "Smokey! Food!"], ["happy", "a", "Dinner! Smokey, dinner!"], ["baby_talk", "a", "Kitty, kitty, kitty! Food!"]],
	&"feed": [["baby_talk", "a", "There you are. Good food. Eat slowly."], ["calm", "a", "The same as yesterday. Your favourite."], ["baby_talk", "s", "Dinner for the best cat in the house."]],
	&"in_way": [["calm", "a", "Excuse me, Smokey."], ["sigh", "a", "Of all the places. Of all the places."], ["baby_talk", "s", "May I pass, your majesty?"], ["scold", "c", "Move, cat."], ["busy", "a", "Kitty, I have to go through there."]],
	&"tripped": [["surprised", "a", "Whoa! Sorry! Sorry, Smokey!"], ["scold", "c", "Do you want to kill me?"], ["worried", "a", "Are you okay? Did I step on you?"]],
	&"night_stir": [["sleepy", "a", "Mmm... Smokey... no..."], ["sleepy", "a", "It is... three... in the morning..."], ["sleepy", "a", "Not... now... kitty."], ["sleepy", "a", "Whatever it is... stop it."]],
	&"night_up": [["sleepy", "a", "What. Are. You doing."], ["sleepy", "c", "I have work tomorrow. Unlike some of us."], ["whisper", "a", "Smokey. It is night. People sleep at night."]],
	&"early": [["sleepy", "a", "It is not even light yet, cat."], ["sleepy", "s", "Okay. Okay. I am awake. Food. I know."]],
	&"morning": [["sleepy", "a", "Good morning, Smokey."], ["sleepy", "s", "Morning, kitty. Did you sleep on my face again?"]],
	&"night": [["sleepy", "a", "Good night, Smokey. Be good."], ["whisper", "s", "Bed time. Leave the tree alone."]],
	&"privacy": [["surprised", "a", "Smokey! Door! A little privacy?"], ["laugh", "s", "Of course. Come in. Everybody come in."]],
	&"alone": [["busy", "a", "Hm. That can't be right."], ["busy", "a", "Where did I put my glasses... oh."], ["busy", "a", "Milk, eggs, bread, cat food."], ["busy", "a", "No, no... yes. That is better."], ["calm", "a", "It is so quiet. Too quiet."], ["sigh", "c", "What a day."]],
	&"call": [["phone", "a", "Yes. Yes, I can hear you. Can you hear me?"], ["phone", "a", "I think we should look at the numbers again."], ["phone", "a", "You are still on mute."], ["phone", "a", "Absolutely. By Friday."], ["phone", "a", "No, that was my cat."], ["phone", "a", "Sorry, could you say that again?"], ["phone", "a", "Let us take that offline."]],
	&"call_cat": [["laugh", "a", "Sorry, that is my cat. Say hello, Smokey."], ["whisper", "c", "Smokey, not now, I am in a call. Off."], ["phone", "a", "Excuse me. A colleague has just come in."]],
	&"cook": [["busy", "a", "A little salt... and a little more."], ["calm", "a", "No, Smokey, this has onions."], ["happy", "a", "Oh, that smells good."]],
	&"litter": [["sigh", "a", "How can one small cat..."], ["calm", "a", "You are welcome, Smokey."]],
	&"bell": [["surprised", "a", "Oh! Coming!"], ["busy", "a", "One moment! I am coming!"]],
	&"door": [["happy", "a", "Thank you! Merry Christmas!"], ["happy", "a", "Oh, that's heavy. Thanks! Good bye!"]],
	&"box": [["calm", "a", "Now, what did I order... and there goes the box."], ["laugh", "s", "Thirty for the thing, and the cat wants the box."]],
	&"tree": [["happy", "a", "Still standing. Good tree."], ["calm", "a", "Smokey, this is a tree. We look, we don't climb."]],
}

static var known := {}
static var _last: Array[String] = []             ## no line comes again before thirty others


static func start() -> void:
	known.clear()
	_last.clear()
	for w in FIRST: known[w] = true


static func learn(word: String) -> void: known[word.to_lower()] = true


## One of the words that a cat learns by itself, "" when it knows all of them.
static func learn_next() -> String:
	for w in LATER:
		if known.has(w): continue
		learn(w)
		return w
	return ""


static func count() -> int:
	var n := 0
	for s: StringName in LINES: n += (LINES[s] as Array).size()
	return n


## [mood, line] for a situation. cross: 0 patient .. 1 cross. love 0 .. 1.
static func pick(situation: StringName, cross: float, love: float, cat_name := "Smokey") -> Array:
	var list: Array = LINES.get(situation, [["calm", "a", "Hm."]])
	var best: Array = list[0]
	var top := -INF
	for l: Array in list:
		var score := randf()
		if l[1] == "s": score += 0.35 if cross < 0.45 or love > 0.8 and cross < 0.7 else -4.0
		if l[1] == "c": score += 0.5 if cross > 0.55 else -4.0
		var k := _last.rfind(l[2])
		if k >= 0: score -= 2.0 + 0.03 * k
		if score > top:
			top = score
			best = l
	_last.append(best[2])
	if _last.size() > 30: _last.pop_front()
	return [StringName(best[0]), line(best[2], cat_name)]


## The words that the cat knows are written in capitals, all others small.
static func line(text: String, cat_name := "Smokey") -> String:
	var out := PackedStringArray()
	for w in text.split(" ", false):
		var bare := _bare(w)
		if bare.begins_with("smokey") or bare.begins_with("smokeeey"): out.append(w.replace("Smokeeey", cat_name).replace("Smokey", cat_name).to_upper())
		elif known.has(bare): out.append(w.to_upper())
		else: out.append(w.to_lower())
	return " ".join(out)


## What the cat hears: "blah blah SMOKEY blah OFF!" At most three times blah in a row.
static func heard(text: String) -> String:
	var out := PackedStringArray()
	var row := 0
	for w in text.split(" ", false):
		var bare := _bare(w)
		if bare == "": continue
		if w == w.to_upper() and bare.length() > 1:
			out.append(w)
			row = 0
			continue
		var end := ""
		for i in range(w.length() - 1, -1, -1):
			if w[i] in ".!?,": end = w[i] + end
			else: break
		row += 1
		if row <= 3: out.append("blah" + end)
		elif end != "" and not out[-1][-1] in ".!?": out[-1] = out[-1].rstrip(",") + end
		if end.contains(".") or end.contains("!") or end.contains("?"): row = 0
	return " ".join(out)


static func _bare(w: String) -> String:
	var s := ""
	for c in w.to_lower():
		if c >= "a" and c <= "z" or c == "'": s += c
	return s
