class_name Perks
extends RefCounted
## The drinks of the zombie mode (1.30.0): each one gives something until you go down. Which ones a player has travels as
## bits in player.perks. Only append.

const TOUGH := 0
const QUICK := 1
const LEGS := 2
const FRIEND := 3
const COUNT := 4

## name, what it does, price, colour of the machine
const LIST := [
	["Tough Tea", "Twice the health", 2500, Color(0.82, 0.16, 0.12)],
	["Quick Cola", "Faster reloads and shots", 3000, Color(0.20, 0.62, 0.24)],
	["Runner's Fizz", "You run faster", 2000, Color(0.95, 0.66, 0.10)],
	["Buddy Juice", "Quick revives, and one for yourself when alone", 1500, Color(0.16, 0.42, 0.85)],
]


static func has(bits: int, which: int) -> bool:
	return bits & (1 << which) != 0


static func with(bits: int, which: int) -> int:
	return bits | (1 << which)


static func title(which: int) -> String:
	return str(LIST[which][0])
