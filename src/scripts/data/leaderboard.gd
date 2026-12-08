class_name Leaderboard
extends Resource

const PATH := "user://meilleurs_scores.tres"
const SIZE := 10

@export var entries: Array[ScoreEntry] = []


static func load_board() -> Leaderboard:
	if ResourceLoader.exists(PATH):
		var saved := ResourceLoader.load(PATH, "", ResourceLoader.CACHE_MODE_IGNORE)
		if saved is Leaderboard:
			return saved.duplicate(true)
	return Leaderboard.new()


func qualifies(score: int) -> bool:
	return score > 0 and (entries.size() < SIZE or score > entries.back().score)


func add(initials: String, score: int, won: bool) -> int:
	if not qualifies(score):
		return -1
	var entry := ScoreEntry.new()
	entry.initials = initials
	entry.score = score
	entry.won = won
	var index := entries.size()
	for i in entries.size():
		if score > entries[i].score:
			index = i
			break
	entries.insert(index, entry)
	if entries.size() > SIZE:
		entries.resize(SIZE)
	return index + 1


func save() -> Error:
	return ResourceSaver.save(self, PATH)
