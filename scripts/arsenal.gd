class_name JohnArsenal
extends RefCounted

const PHYSGUN_INDEX := 10

# Arbitrary gameplay values, unrelated to real weapon construction.
const ITEMS = [
 {"id":"pistol","name":"Пистолет","capacity":12,"damage":46.0,"interval":0.23,"reload":1.25,"automatic":false,"pellets":1,"spread":0.0,"position":Vector3(0.23,-0.25,-0.48),"muzzle":Vector3(0,0.10,-0.225),"recoil":0.16},
 {"id":"ak44","name":"АК-44","capacity":30,"damage":32.0,"interval":0.105,"reload":1.9,"automatic":true,"pellets":1,"spread":0.008,"position":Vector3(0.22,-0.30,-0.52),"muzzle":Vector3(0,0.125,-0.628),"recoil":0.10},
 {"id":"shotgun","name":"Дробовик","capacity":6,"damage":15.0,"interval":0.85,"reload":2.2,"automatic":false,"pellets":6,"spread":0.045,"position":Vector3(0.22,-0.30,-0.55),"muzzle":Vector3(0,0.045,-0.700),"recoil":0.25},
 {"id":"grenade","name":"Граната","capacity":1,"damage":0.0,"interval":0.7,"reload":1.5,"automatic":false,"pellets":0,"spread":0.0,"position":Vector3(0.24,-0.24,-0.45),"muzzle":Vector3.ZERO,"recoil":0.12},
 {"id":"sniper","name":"Снайперская винтовка","capacity":5,"damage":100.0,"interval":1.25,"reload":2.8,"automatic":false,"pellets":1,"spread":0.004,"position":Vector3(0.22,-0.30,-0.53),"muzzle":Vector3(0,0.02,-0.83),"sight":0.08,"range":200.0,"scope":true,"recoil":0.24},
 {"id":"machete","name":"Мачете","kind":"melee","capacity":0,"damage":29.0,"range":2.0,"interval":0.62,"reload":1.0,"automatic":true,"pellets":0,"spread":0.0,"position":Vector3(0.23,-0.24,-0.45),"muzzle":Vector3.ZERO,"recoil":0.0},
 {"id":"scalpel","name":"Скальпель","kind":"melee","capacity":0,"damage":7.0,"range":1.15,"interval":0.32,"reload":1.0,"automatic":true,"pellets":0,"spread":0.0,"position":Vector3(0.23,-0.24,-0.40),"muzzle":Vector3.ZERO,"recoil":0.0},
 {"id":"kitchen_knife","name":"Кухонный нож","kind":"melee","capacity":0,"damage":18.0,"range":1.55,"interval":0.44,"reload":1.0,"automatic":true,"pellets":0,"spread":0.0,"position":Vector3(0.23,-0.24,-0.43),"muzzle":Vector3.ZERO,"recoil":0.0},
 {"id":"molotov","name":"Коктейль Молотова","kind":"throw","capacity":1,"damage":0.0,"interval":0.8,"reload":1.4,"automatic":false,"pellets":0,"spread":0.0,"position":Vector3(0.24,-0.24,-0.45),"muzzle":Vector3.ZERO,"recoil":0.10},
 {"id":"throwing_knife","name":"Метательный нож","kind":"melee","capacity":4,"damage":24.0,"range":1.5,"interval":0.55,"reload":1.3,"automatic":true,"pellets":0,"spread":0.0,"position":Vector3(0.24,-0.24,-0.43),"muzzle":Vector3.ZERO,"recoil":0.0},
 {"id":"physgun","name":"Физик-ган","kind":"physgun","capacity":0,"interval":0.0,"reload":0.0,"automatic":false,"pellets":0,"position":Vector3(0.23,-0.25,-0.48),"muzzle":Vector3(0,0.12,-0.405),"recoil":0.0}
]

const IMPACTS = {
 "pistol":{"push":7.0,"mark_width":0.92,"mark_depth":0.90,"bone":0.90,"travel":0.31,"exit_radius":0.043},
 "ak44":{"push":8.0,"mark_width":0.80,"mark_depth":1.20,"bone":1.10,"travel":0.44,"exit_radius":0.061},
 "shotgun":{"push":34.0,"mark_width":0.68,"mark_depth":0.69,"bone":1.04,"travel":0.29,"exit_radius":0.073},
 "sniper":{"push":16.0,"mark_width":1.30,"mark_depth":1.32,"bone":1.38,"travel":0.56,"exit_radius":0.103},
 "grenade":{"push":2.5,"mark_width":0.80,"mark_depth":0.87,"bone":0.79,"travel":0.27},
 "machete":{"push":4.1,"length":1.28,"width":1.12,"depth":1.20,"reach":0.13},
 "scalpel":{"push":0.38,"length":0.72,"width":0.64,"depth":0.63,"reach":0.052},
 "kitchen_knife":{"push":1.40,"length":0.96,"width":0.88,"depth":1.05,"reach":0.122},
 "throwing_knife":{"push":2.25,"length":0.81,"width":0.79,"depth":1.18,"reach":0.143},
 "molotov":{"push":1.7}
}

static func valid_index(index: int) -> int:
 return wrapi(index,0,ITEMS.size())

static func mode(index: int) -> String:
 var item: Dictionary = ITEMS[valid_index(index)]
 return "grenade" if item.id=="grenade" else str(item.get("kind","firearm"))

static func full_magazines() -> Array[int]:
 var result: Array[int] = []
 for item in ITEMS: result.append(int(item.capacity))
 return result

static func sight_height(index: int) -> float:
 return float(ITEMS[index].get("sight",[0.12,0.187,0.077,0.0][index] if index<4 else 0.0))
