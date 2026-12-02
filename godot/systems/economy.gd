extends RefCounted

const BUY := {0: 4, 1: 3, 2: 12, 3: 14}
const CAMPAIGN_STOCK := {
	5: [12, 1], 6: [14, 1], 7: [14, 1], 8: [16, 1], 10: [16, 1], 41: [6, 1],
	42: [8, 1], 46: [7, 1], 47: [8, 1], 49: [9, 1], 13: [24, 11], 52: [25, 11],
	54: [32, 11], 56: [30, 11], 43: [12, 11], 48: [14, 11], 51: [13, 11], 17: [28, 11],
	21: [37, 21], 24: [44, 21], 53: [55, 21], 57: [62, 31],
}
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
