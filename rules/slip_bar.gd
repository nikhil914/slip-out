class_name SlipBar
extends RefCounted
## A bar of 1 to 3 cells. The head leads; the rest trail behind it.

const DIRS: Array[Vector2i] = [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]

var head: Vector2i
var dir: int
var length: int
var spin: bool


func _init(h: Vector2i, d: int, l: int = 1, s: bool = false) -> void:
	head = h
	dir = d
	length = l
	spin = s


func step() -> Vector2i:
	return DIRS[dir]


func cells() -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for i: int in length:
		out.append(head - step() * i)
	return out
