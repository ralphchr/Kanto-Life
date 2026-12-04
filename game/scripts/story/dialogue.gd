class_name Dialogue
extends RefCounted
## Central English dialogue and story captions. Kept in one place for future localization.

const SPEAKER_ME: String = "Me"

const INTRO: Array[String] = [
	"Summer vacation is finally here!",
	"I've got 50 pesos and 10 pogs in my bag.",
	"Everyone on the Kanto is already out on the street.",
	"My goal this summer: collect all 30 pogs for the album!",
	"Time to step outside and see who wants to play.",
]

const ENDING: Array[String] = [
	"All 30 pogs are stamped in the album!",
	"From the waiting shed to the Patintero court, we played all summer.",
	"Best friends, best matches, best Kanto ever.",
	"The greatest summer vacation of my life!",
]

## Each character has 8-10 unique lines (<= 48 chars) split across afternoon, sunset, and night.
const BARKS: Dictionary = {
	&"buboy": {
		&"afternoon": [
			"Wanna play pogs? I promise I'll go easy!",
			"My lucky cap never misses a slam!",
			"Meet me at the waiting shed, let's stack!",
			"I woke up early just to practice!",
			"Bet 3 pogs? Come on, don't be shy!",
		],
		&"sunset": [
			"One more match before the streetlights come on!",
			"Golden hour makes my slammer shine!",
		],
		&"night": [
			"Aw man, Mom's calling me in for dinner.",
			"Tomorrow morning, rematch at the shed!",
		],
	},
	&"tisoy": {
		&"afternoon": [
			"Slow and steady wins the match.",
			"Watch the stack height before you slam.",
			"I keep my best pogs neatly sorted.",
			"Want a fair match? Two to five pogs.",
			"Reading the wind helps your aim.",
		],
		&"sunset": [
			"Cooling down nicely. Good time for a break.",
			"Sunset shadows make the street look peaceful.",
		],
		&"night": [
			"Too dark to spot a flipped pog now.",
			"See you tomorrow once the store restocks!",
		],
	},
	&"ineng": {
		&"afternoon": [
			"Bring your best slammer. I don't lose twice.",
			"My gilid slammer hits the sweet spot.",
			"Three pogs minimum. Don't waste my time.",
			"Think you can beat my streak?",
			"Step up to the shed if you're ready.",
		],
		&"sunset": [
			"Last chance to beat me before nightfall.",
			"Sunset matches are my favorite.",
		],
		&"night": [
			"Matches are over. Save your energy for dawn.",
			"I'll be waiting at the shed tomorrow.",
		],
	},
	&"tambay": {
		&"afternoon": [
			"Nice weather. I'm not going anywhere.",
			"Best seat on the whole Kanto right here.",
			"Watched three kids flip pogs all morning.",
			"Need directions? Everything's on one street.",
			"Keep an eye on the Sari-Sari Store line.",
		],
		&"sunset": [
			"Breeze always picks up right around sunset.",
			"Love watching the sky turn orange from here.",
		],
		&"night": [
			"Quiet night on the Kanto. Head home soon.",
			"Even the stray dogs are turning in.",
		],
	},
	&"lola": {
		&"afternoon": [
			"Don't stay in the sun too long, dear!",
			"Drink plenty of water between games.",
			"You kids remind me of my own summer days.",
			"Careful crossing the Patintero court!",
			"Have you visited the Sari-Sari Store yet?",
		],
		&"sunset": [
			"The breeze feels wonderful this evening.",
			"Time to sweep the porch before dark.",
		],
		&"night": [
			"It's late, sweetheart. Time to go home.",
			"Get some rest for tomorrow's games!",
		],
	},
	&"tito": {
		&"afternoon": [
			"Nothing beats hot coffee on a warm day!",
			"I used to be the pogs champ on this block.",
			"Show me how kids play these days!",
			"Respect the line at the store, alright?",
			"Good posture makes a better slammer throw.",
		],
		&"sunset": [
			"Neighbors are heading home from work.",
			"Almost time for dinner on the grill!",
		],
		&"night": [
			"Streetlights are on. Wrap it up, kiddo.",
			"See you bright and early at dawn!",
		],
	},
	&"vendor": {
		&"afternoon": [
			"Ice-cold treats! Fresh from the freezer!",
			"Sweetened up and ready for summer!",
			"Grab a snack before your next match!",
			"Sari-Sari Store has the pogs you need!",
			"Try your luck on the Bunot-Bunot board!",
		],
		&"sunset": [
			"Last call for afternoon snacks!",
			"Sold half my cooler already today!",
		],
		&"night": [
			"Packing up the cart for the night.",
			"Fresh batch ready first thing at dawn!",
		],
	},
	&"customer": {
		&"afternoon": [
			"The line's moving pretty fast today.",
			"I'm saving up for a Bigat slammer.",
			"Heard Bunot-Bunot has legendary pogs!",
			"Always check your change at the counter.",
			"Softdrinks help me focus in pogs.",
		],
		&"sunset": [
			"Picking up snacks before dinner.",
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
