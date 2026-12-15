extends Node
## Сохранения в JSON. Запись идёт во временный файл, затем он заменяет основной:
## если ОС убьёт приложение во время записи, прежнее сохранение уцелеет.

const SAVE_PATH: String = "user://save.json"
const TMP_PATH: String = "user://save.tmp"
const BACKUP_PATH: String = "user://save.bak"
const VERSION: int = 1


func save_game() -> bool:
	var data: Dictionary = {"version": VERSION}
	EventBus.game_saving.emit(data)

	var file: FileAccess = FileAccess.open(TMP_PATH, FileAccess.WRITE)
	if file == null:
		push_error("Не удалось открыть файл сохранения: %s" % error_string(FileAccess.get_open_error()))
		return false
	file.store_string(JSON.stringify(data, "\t"))
	file.close()

	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.copy_absolute(SAVE_PATH, BACKUP_PATH)
	return DirAccess.rename_absolute(TMP_PATH, SAVE_PATH) == OK


## Читает сохранение (или резервную копию) и рассылает его подписчикам.
## Внимание: JSON возвращает все числа как float — приводите к int при чтении.
func load_game() -> bool:
	for path: String in [SAVE_PATH, BACKUP_PATH]:
		var data: Dictionary = _read(path)
		if not data.is_empty():
			EventBus.game_loaded.emit(data)
			return true
	return false


func _read(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if parsed is Dictionary:
		return parsed
	push_warning("Повреждённое сохранение: %s" % path)
	return {}
