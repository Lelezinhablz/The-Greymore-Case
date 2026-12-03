extends Node

signal unlocked(id: String)

var _unlocked := {}

func unlock(id: String) -> bool:
	if _unlocked.has(id):
		return false
	_unlocked[id] = true
	unlocked.emit(id)
	return true

func is_unlocked(id: String) -> bool:
	return _unlocked.has(id)

func reset() -> void:
	_unlocked.clear()
