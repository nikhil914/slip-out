class_name SlipLevel
extends Resource

@export var width: int = 5
@export var height: int = 5
## Share of cells to fill, 0 to 1.
@export var fill: float = 0.7
## Relative chance of bars of length 1, 2 and 3.
@export var length_weights: PackedFloat32Array = PackedFloat32Array([1.0, 0.0, 0.0])
@export var spins: int = 0
@export var hearts: int = 3
@export var hints: int = 1
@export var refunds: int = 1
@export var seed: int = 1
## Marked Hard on the map and in the title.
@export var hard: bool = false
