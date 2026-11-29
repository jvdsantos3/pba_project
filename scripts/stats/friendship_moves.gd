extends RefCounted






static func power(move: String, friend: int) -> int:
	var f: = clampi(friend, 0, 255)
	var p: = 10 * f / 25 if move == "return" else 10 * (255 - f) / 25
	return maxi(1, p)



static func tier(move: String, friend: int) -> int:
	var f: = clampi(friend, 0, 255)
	if move == "return":
		if f <= 60:
			return 0
		if f <= 91:
			return 1
		if f <= 200:
			return 2
		return 3
	if f <= 30:
		return 3
	if f <= 100:
		return 2
	if f <= 200:
		return 1
	return 0



const RETURN_HOP: = [0.5, 0.8, 1.1, 1.4]

const ANGER_MARKS: = [0, 1, 1, 2]
