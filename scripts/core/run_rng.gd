class_name RunRng
extends RefCounted
## 分流确定性随机管理器：将地图、掉落、战斗判定与纯视觉/音效随机彻底隔离，
## 防止视觉粒子或音效音高随机污染同一 Seed 下的肉鸽房间与掉落复现。

const _SALT_MAP := 0x1F123BB5
const _SALT_LOOT := 0x5A17C3E1
const _SALT_COMBAT := 0x3C6EF372
const _SALT_FX := 0x7F4A7C15

static var _map: RandomNumberGenerator = null
static var _loot: RandomNumberGenerator = null
static var _combat: RandomNumberGenerator = null
static var _fx: RandomNumberGenerator = null
static var _initialized: bool = false
static var current_seed: int = 0

static func _ensure_init() -> void:
	if _initialized and _map != null and _loot != null and _combat != null and _fx != null:
		return
	seed_run(0)

static func seed_run(base_seed: int) -> int:
	var resolved_seed: int = base_seed
	if resolved_seed <= 0:
		var entropy := RandomNumberGenerator.new()
		entropy.randomize()
		resolved_seed = maxi(1, entropy.randi() & 0x7FFFFFFF)
	current_seed = resolved_seed
	_map = RandomNumberGenerator.new()
	_map.seed = resolved_seed ^ _SALT_MAP
	_loot = RandomNumberGenerator.new()
	_loot.seed = resolved_seed ^ _SALT_LOOT
	_combat = RandomNumberGenerator.new()
	_combat.seed = resolved_seed ^ _SALT_COMBAT
	_fx = RandomNumberGenerator.new()
	_fx.seed = resolved_seed ^ _SALT_FX
	_initialized = true
	return current_seed

static func map() -> RandomNumberGenerator:
	_ensure_init()
	return _map

static func loot() -> RandomNumberGenerator:
	_ensure_init()
	return _loot

static func combat() -> RandomNumberGenerator:
	_ensure_init()
	return _combat

static func fx() -> RandomNumberGenerator:
	_ensure_init()
	return _fx

static func shuffle_array(rng: RandomNumberGenerator, arr: Array) -> void:
	if arr.size() <= 1:
		return
	for i in range(arr.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var tmp: Variant = arr[i]
		arr[i] = arr[j]
		arr[j] = tmp

static func pick_index(rng: RandomNumberGenerator, size: int) -> int:
	if size <= 0:
		return -1
	return rng.randi_range(0, size - 1)
