class_name WildFriend
extends RefCounted








const MAX: = 75



const BANDS: = [
	[0, 14, "WARY"], 
	[15, 34, "SHY"], 
	[35, 49, "EASY"], 
	[50, 69, "CLOSE"], 
	[70, 75, "BONDED"], 
]



const CATCH_OPEN: = 50

const BUBBLE: = 70


const WALK_EVERY: = 15.0
const PET_GAIN: = 2
const FEED_GAIN: = 3
const PICNIC_GAIN: = 6


const MAX_FRIENDS: = 3


const LOST_M: = 20.0
const LOST_S: = 5.0


const START_PICNIC: = 25
const START_RESCUE: = 25
const START_WOUNDED: = 10


const PLAYER_WALK: = 4.0
const PLAYER_SPRINT: = 7.0


static func clamp_f(v: int) -> int:
	return clampi(v, 0, MAX)



static func word(f: int) -> String:
	var v: = clamp_f(f)
	for b in BANDS:
		if v >= b[0] and v <= b[1]:
			return b[2]
	return BANDS[BANDS.size() - 1][2]




static func distance(f: int) -> float:
	return 2.0 + float(MAX - clamp_f(f)) * 0.0533




static func speed(f: int) -> float:
	return 3.4 + float(clamp_f(f)) * 0.012


static func can_catch(f: int) -> bool:
	return clamp_f(f) >= CATCH_OPEN



static func catch_odds(f: int) -> float:
	var v: = clamp_f(f)
	if v < CATCH_OPEN:
		return 0.0
	if v < 60:
		return 0.8
	if v < BUBBLE:
		return 0.9
	return 1.0


static func has_bubble(f: int) -> bool:
	return clamp_f(f) >= BUBBLE



static func in_save(f: int) -> bool:
	return clamp_f(f) >= BUBBLE



static func mon_friend(f: int) -> int:
	return 60 + clamp_f(f)



static func walk_gain(dt: float) -> int:
	return 1 if dt >= WALK_EVERY else 0



static func band_index(f: int) -> int:
	var v: = clamp_f(f)
	for i in BANDS.size():
		if v >= BANDS[i][0] and v <= BANDS[i][1]:
			return i
	return BANDS.size() - 1



static func may_invite(friends_held: int) -> bool:
	return friends_held < MAX_FRIENDS
