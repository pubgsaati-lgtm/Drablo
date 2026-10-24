extends SceneTree
var failures:=0
func check(value:bool,label:String) -> void:
	print(("PASS: " if value else "FAIL: ")+label)
	if not value:failures+=1
func _initialize() -> void:
	var factory=load("res://scenes/ui/icon_factory.gd")
	var sword=factory.icon("iron_sword","weapon","sword",Color.BLUE)
	var potion=factory.icon("potion","consumable","",Color.RED)
	var ring=factory.icon("ring","armor","",Color.GOLD)
	check(sword is Texture2D and sword.get_size()==Vector2(56,56),"generated weapon icon exists")
	check(potion is Texture2D and potion.get_size()==Vector2(56,56),"generated consumable icon exists")
	check(ring is Texture2D and ring.get_size()==Vector2(56,56),"generated jewelry icon exists")
	check(factory.icon("iron_sword","weapon","sword",Color.BLUE)==sword,"icons are cached")
	check(factory.icon("iron_sword","weapon","sword",Color.GREEN)!=sword,"different rarities have distinct icons")
	var skill=factory.icon("bone_shard","skill","projectile",Color.PURPLE)
	check(skill is Texture2D and skill.get_size()==Vector2(56,56),"skill tree gets generated visuals")
	quit(1 if failures else 0)
