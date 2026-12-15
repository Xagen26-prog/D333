class_name ObjectPool
extends RefCounted
## Пул нод: всё создаётся заранее, в бою нет instantiate/free.
## Ноды обязаны иметь поле active.

var items: Array[Node] = []
var _next: int = 0


func _init(parent: Node, count: int, factory: Callable) -> void:
	for i: int in count:
		var node: Node = factory.call()
		parent.add_child(node)
		items.append(node)


## Свободная нода; если все заняты — переиспользуется самая старая.
func acquire() -> Node:
	for i: int in items.size():
		var node: Node = items[(_next + i) % items.size()]
		if not node.get("active"):
			_next = (_next + i + 1) % items.size()
			return node
	_next = (_next + 1) % items.size()
	return items[_next]
