extends SceneTree
var failures := 0
func check(ok: bool, label: String) -> void:
 print(('PASS: ' if ok else 'FAIL: ') + label)
 if not ok: failures += 1
class Arena extends Node2D:
 var enemies: Array = []
 var companions: Array = []
 var audio = null
 var player
func _initialize(): call_deferred('run')
func run():
 var state = load('res://systems/character/game_state.gd').new(); state.new_character('Durability')
 var actor = load('res://systems/combat/actor.gd').new(); actor.is_player = true; actor.state = state
 var weapon: String = state.bag.equipment.main_hand
 state.bag.items[weapon].affixes = [{'flat':{'max_hp':100.0,'max_mana':100.0,'max_stamina':100.0}}]
 state.hp = state.max_hp(); state.mana = state.max_mana(); state.stamina = state.stats().max_stamina
 var before: float = state.hp
 actor.wear_equipment('main_hand',1000)
 check(state.hp < before and state.hp <= state.max_hp() and state.mana <= state.max_mana() and state.stamina <= state.stats().max_stamina,'durability break clamps all derived resources immediately')
 actor.free()
 var arena = Arena.new(); root.add_child(arena)
 var enemy = load('res://systems/combat/actor.gd').new()
 enemy.definition = load('res://data/enemies/grave_guard.tres').duplicate(); enemy.definition.behavior = 'caster'
 enemy.world = arena; enemy.facing = Vector2.RIGHT; enemy.statuses = {'weaken':{'power':0.5,'duration':5}}
 arena.add_child(enemy); enemy.set_physics_process(false); enemy.impact()
 var shot = arena.get_child(arena.get_child_count()-1)
 check(is_equal_approx(shot.damage, enemy.definition.damage * 0.5),'ranged enemy damage respects weaken')
 shot.free()
 enemy.definition.boss = true; enemy.definition.phases = [{'hp_below':0.8,'damage_multiplier':2.0,'projectile_speed':700.0}]
 enemy.hp = 20; enemy.max_health = 100; enemy.impact()
 shot = arena.get_child(arena.get_child_count()-1)
 check(is_equal_approx(shot.damage,enemy.definition.damage) and shot.speed == 700,'actual projectile uses custom boss phase damage and speed')
 shot.free(); arena.free()
 var cache = load('res://systems/animation/asset_cache.gd')
 for path in ['ancient_fir.png','kulkapi_cottage.png','moss_ground.png']:
  var texture: Texture2D = cache.texture('res://assets/environment/'+path)
  check(texture != null and texture.get_width() > 1000 and cache.texture('res://assets/environment/'+path) == texture,'environment texture loads and reuses cache: '+path)
 quit(1 if failures else 0)
