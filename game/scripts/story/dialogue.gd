class_name Dialogue
extends RefCounted
## Central English dialogue and story captions. Kept in one place for future localization.

const SPEAKER_ME: String = "Me"

const INTRO: Array[String] = [
	"Christmas break is finally here!",
	"I've got 50 pesos and 10 pogs in my bag.",
	"The whole street is lit up with parols.",
	"My goal this Pasko: collect all 30 pogs for the album!",
	"I have until December 24, or someone else takes the champion title.",
	"Time to step outside and see who wants to play.",
]

## The deadline passed with the album incomplete. %s is the rival's name.
const CHAMPION: Array[String] = [
	"It's December 25. Merry Christmas... I think?",
	"The whole street is shouting one name: %s!",
	"%s reached 30 pogs and is hailed as the Kanto Champion!",
	"My album still has empty spaces. Game over.",
]

const ENDING: Array[String] = [
	"All 30 pogs are stamped in the album!",
	"From the waiting shed to the Patintero court, we played all break.",
	"Best friends, best matches, best Kanto ever.",
	"The best Christmas break of my life!",
]

## Each character has 8-10 unique lines (<= 48 chars) split across afternoon, sunset, and night.
const BARKS: Dictionary = {
	&"buboy": {
		&"afternoon": [
			"Merry Christmas! Wanna play pogs?",
			"My ninong gave me a new slammer!",
			"Meet me at the waiting shed, let's stack!",
			"Pasko is almost here! One more match?",
			"Bet 3 pogs? It's Christmas, don't be shy!",
		],
		&"sunset": [
			"One more match before the streetlights come on!",
			"The parols look so pretty tonight!",
		],
		&"night": [
			"Mom wants me home to help with Noche Buena.",
			"Tomorrow morning, rematch at the shed!",
		],
	},
	&"tisoy": {
		&"afternoon": [
			"Slow and steady wins the match.",
			"Watch the stack height before you slam.",
			"I keep my best pogs in a Christmas tin.",
			"Want a fair match? Two to five pogs.",
			"Cool breeze today. Perfect for a game.",
		],
		&"sunset": [
			"The string lights are coming on. So nice!",
			"Christmas dusk makes the whole street glow.",
		],
		&"night": [
			"The carolers are out. Can you hear them?",
			"See you tomorrow once the store restocks!",
		],
	},
	&"ineng": {
		&"afternoon": [
			"Bring your best slammer. I don't lose twice.",
			"My gilid slammer hits the sweet spot.",
			"Three pogs minimum. Even at Christmas.",
			"Think you can beat my streak?",
			"Step up to the shed if you're ready.",
		],
		&"sunset": [
			"Last match before the parols light up.",
			"Christmas sunset matches are my favorite.",
		],
		&"night": [
			"Go enjoy the lights. Rematch tomorrow!",
			"I'll be waiting at the shed tomorrow.",
		],
	},
	&"tambay": {
		&"afternoon": [
			"Merry Christmas. I'm not going anywhere.",
			"Best seat on the whole Kanto right here.",
			"Watched the kids hang parols all morning.",
			"Need directions? Everything's on one street.",
			"Keep an eye on the Sari-Sari Store line.",
		],
		&"sunset": [
			"The evening breeze feels like Pasko.",
			"Love watching the lights come on from here.",
		],
		&"night": [
			"Quiet night on the Kanto. Listen for carolers.",
			"Even the stray dogs love the parols.",
		],
	},
	&"lola": {
		&"afternoon": [
			"Merry Christmas, dear! Eat enough today.",
			"Drink plenty of water between games.",
			"You kids remind me of my own Pasko days.",
			"Careful crossing the Patintero court!",
			"Have you visited the Sari-Sari Store yet?",
		],
		&"sunset": [
			"The cool breeze feels like Pasko.",
			"Time to light the parol before dark.",
		],
		&"night": [
			"It's late, sweetheart. Time to go home.",
			"Rest well. Simbang gabi is early!",
		],
	},
	&"tito": {
		&"afternoon": [
			"Nothing beats hot coffee in the cool air!",
			"I used to be the pogs champ on this block.",
			"Show me how kids play these days!",
			"Respect the line at the store, alright?",
			"Good posture makes a better slammer throw.",
		],
		&"sunset": [
			"The ham is almost ready for Noche Buena!",
			"Neighbors are hanging the last lights.",
		],
		&"night": [
			"The lights are on. Wrap it up, kiddo.",
			"See you bright and early at dawn!",
		],
	},
	&"vendor": {
		&"afternoon": [
			"Hot bibingka and puto bumbong, fresh!",
			"Sweet treats for a sweet Christmas!",
			"Grab a snack before your next match!",
			"Sari-Sari Store has the pogs you need!",
			"Try your luck on the Bunot-Bunot board!",
		],
		&"sunset": [
			"Last call for bibingka this afternoon!",
			"Sold half my puto bumbong already today!",
		],
		&"night": [
			"Packing up the cart for the night.",
			"Fresh batch ready first thing at dawn!",
		],
	},
	&"customer": {
		&"afternoon": [
			"The line's moving fast. Merry Christmas!",
			"I'm saving up for a Bigat slammer.",
			"Heard Bunot-Bunot has legendary pogs!",
			"Always check your change at the counter.",
			"I'm buying a gift for my cousin.",
		],
		&"sunset": [
			"Picking up snacks for Noche Buena.",
			"Glad I beat the evening rush!",
		],
		&"night": [
			"Store's closing up. Better head home.",
			"I'll come back when it restocks at dawn.",
		],
	},
}


static func get_barks(npc_id: StringName, phase: StringName = &"afternoon") -> Array[String]:
	var entry: Dictionary = BARKS.get(npc_id, BARKS[&"tambay"]) as Dictionary
	var result: Array[String] = []
	for line: String in entry.get(phase, []) as Array:
		result.append(line)
	for line: String in entry.get(&"afternoon", []) as Array:
		if not result.has(line):
			result.append(line)
	return result
