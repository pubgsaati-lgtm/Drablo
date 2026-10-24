@tool
extends Resource
class_name ItemDefinition

@export var id: String = ""
@export var title: String = ""
@export_enum("Common", "Rare", "Epic", "Legendary", "Mythic") var rarity: int = 0
@export_enum("weapon", "consumable", "armor", "material") var kind: String = "weapon"
@export var power: float = 0.0
@export var tint: Color = Color.WHITE
@export var width: int = 1
@export var height: int = 1
@export var max_stack: int = 1
@export var slots: Array[String] = []
@export var use_effect: String = "heal"
@export var modifiers: Dictionary = {}
@export var icon: Texture2D
@export var required_level: int = 1
@export var required_attributes: Dictionary = {}
@export var price: int = 0
@export var weight: float = 0.0
@export var visual_type: String = ""
@export var required_classes: Array[String] = []
@export var set_id: String = ""
@export var unique_effect: String = ""
@export var curse_modifiers: Dictionary = {}
@export var skill_bonuses: Dictionary = {}
