extends Resource
class_name ItemDefinition

@export var id: String = ""
@export var title: String = ""
@export_enum("Common", "Rare", "Epic", "Legendary", "Mythic") var rarity: int = 0
@export_enum("weapon", "consumable") var kind: String = "weapon"
@export var power: float = 0.0
@export var tint: Color = Color.WHITE
