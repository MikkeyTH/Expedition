extends RefCounted

const BUY := {0: 4, 1: 3, 2: 12, 3: 14}
const SELL := [2, 1, 5, 6]
const ROLES := ["Лесник", "Рудокоп", "Ремесленник"]
const MATERIAL_PRICES := [4, 5, 7]
const BENCH_RECIPES := ["plank", "ingot", "cloak", "helmet"]
const ORDERS := {
	"plank": {"cost": Vector3i(3, 0, 0), "seconds": 20},
	"ingot": {"cost": Vector3i(1, 0, 1), "seconds": 25},
	"cloak": {"cost": Vector3i(0, 0, 4), "seconds": 35},
	"helmet": {"cost": Vector3i(0, 1, 5), "seconds": 40},
	"research": {"cost": Vector3i(3, 2, 6), "seconds": 30},
	"potion": {"cost": Vector3i(1, 0, 2), "seconds": 14},
	"seal": {"cost": Vector3i(4, 5, 10), "seconds": 35},
	"scroll": {"cost": Vector3i(2, 2, 6), "seconds": 22},
}
