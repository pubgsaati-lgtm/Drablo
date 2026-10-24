extends Resource
## Rates are per real simulation second. Needs use 0=healthy, 100=critical.
@export var hunger_rate: float = 0.018
@export var thirst_rate: float = 0.028
@export var fatigue_rate: float = 0.012
@export var rest_rate: float = 0.16
@export var wetting_rate: float = 0.5
@export var drying_rate: float = 0.06
@export var thermal_rate: float = 0.002
@export var cold_threshold: float = 35.0
@export var heat_threshold: float = 39.0
@export var disease_exposure_seconds: float = 240.0
@export var disease_rate: float = 0.018
@export var critical_need: float = 90.0
