class_name Perks
extends RefCounted
## The drinks of the zombie mode (1.30.0): each one gives something until you go down. Which ones a player has travels as
## bits in player.perks. Only append.

const TOUGH := 0
const QUICK := 1
const LEGS := 2
const FRIEND := 3
const DOUBLE := 4 # (1.31.0)
const BOOM := 5
const COUNT := 6

## name, what it does, price, colour of its light, and what its machine, song and sting are called
## (assets/fps/drink_KEY.glb, the sounds jingle_KEY and sting_KEY).
const LIST := [
	["Tough Tea", "Two and a half times the health", 2500, Color(0.90, 0.18, 0.12), "tea"],
	["Quick Cola", "You reload twice as fast", 3000, Color(0.30, 0.86, 0.34), "cola"],
	["Runner's Fizz", "You run faster", 2000, Color(1.0, 0.72, 0.16), "fizz"],
	["Buddy Juice", "Quicker revives and healing", 1500, Color(0.30, 0.62, 1.0), "juice"],
	["Double Shot", "Every shot is two, and they come faster", 2000, Color(1.0, 0.52, 0.18), "shot"],
	["Ginger Boom", "Your own blasts do nothing to you, and a slide into the dead goes off", 2000, Color(0.72, 0.36, 1.0), "boom"],
]


static func has(bits: int, which: int) -> bool:
	return bits & (1 << which) != 0


static func with(bits: int, which: int) -> int:
	return bits | (1 << which)


static func title(which: int) -> String:
	return str(LIST[which][0])


static func key(which: int) -> String:
	return str(LIST[which][4])


static func count(bits: int) -> int:
	var n := 0
	for i in COUNT:
		n += int(has(bits, i))
	return n
