class_name TutorialTexts
extends RefCounted
## All the "How to play" wording in one place. Each game: its name (shown on the sticker) and its steps,
## each step is [title, text]. Keep every step to 1-3 short sentences. Used by TutorialOverlay.

const GAMES: Dictionary = {
	&"pogs": {
		"name": "Pogs",
		"steps": [
			["The goal", "You and your rival each put the same number of Pogs in one stack, picture side up. Slam the stack, and every Pog that flips over is yours."],
			["Pick a rival and a bet", "Pick a rival, then how many Pogs to bet. Faded numbers are bets your rival will not take or a bag cannot cover. Press Enter or click CHALLENGE! to start."],
			["Who slams first?", "Play Bato-bato-pik. Press 1 for Rock, 2 for Scissors or 3 for Paper, or click a hand. The winner slams first, and a tie is played again."],
			["Slam!", "Press Space, E or click once to lock the aim cursor in the green zone. Press again to stop the power needle in the gold sweet spot. Then your rival slams, and you take turns."],
			["Winning", "The match ends when the stack is empty, and you keep the Pogs you won. Win more Pogs than the rival to win the match. New designs go in your album."],
		],
	},
	&"bunot": {
		"name": "Bunot-Bunot",
		"steps": [
			["The goal", "Pay ₱5 to pull one paper slip off the board and win the prize written under it. The board has 30 slips, numbered 1 to 30."],
			["How to draw", "Click a slip on the board to draw it. You need at least ₱5 in your wallet. Use Draw Again for another try."],
			["The prizes", "The PRIZES list shows what is left on the board: Sayang (nothing), candy, ₱5, blind packs, rare Pogs and one legendary Pog. A drawn slip is gone for good, so no number comes up twice."],
			["A new board", "When all 30 slips are drawn, a fresh board is shuffled. Bunot-Bunot is the only place to win the two legendary Pogs. Click Leave when you are done."],
		],
	},
	&"patintero": {
		"name": "Patintero",
		"steps": [
			["Pick your side", "Choose Runner to cross the court, or Guard to protect a chalk line. The computer plays everyone else on both teams."],
			["Runners", "Hold WASD or the arrow keys to move. A tap moves you only a little. Cross all 3 chalk lines to the finish, then make it back. Crossing a line makes you pause for a moment."],
			["Guards", "Pick a line, then slide along it with WASD or the arrow keys. The Patotot guards the center line left and right, and the other guards slide up and down. Touch a runner to tag them out."],
			["Win or lose", "Runners win when one runner finishes the round trip. Guards win when every runner is tagged, or when the 90 seconds run out."],
			["Prize", "You earn 20 coins for each win, for the first 3 paid wins of the day. After that Patintero is just for fun until tomorrow."],
		],
	},
	&"store": {
		"name": "Sari-Sari Store",
		"button": "? How to use",
		"steps": [
			["Welcome", "Spend your pesos on snacks, blind packs of Pogs and special items. Ice candy helps in Patintero, and softdrinks help in Pogs."],
			["Browse the shelf", "Click the left and right arrows to look through the shelves. Click an item to read about it, then click Add to basket."],
			["Basket", "Undo takes the last item out of your basket. Buy pays for everything in it. If you cannot afford something or it is sold out, a message tells you why."],
			["The line", "Other kids wait in the line at the bottom left. They buy from the same stock as you, and the shelves fill up again every morning."],
		],
	},
}


static func has_game(id: StringName) -> bool:
	return GAMES.has(id)


static func game_name(id: StringName) -> String:
	return String((GAMES[id] as Dictionary)["name"])


static func button_text(id: StringName) -> String:
	return String((GAMES[id] as Dictionary).get("button", "? How to play"))


static func steps(id: StringName) -> Array:
	return (GAMES[id] as Dictionary)["steps"]
