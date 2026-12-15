class_name Npc
extends Interactable
## A townsperson configured by an NpcData resource. `interact` opens the dialogue box
## (Events.dialogue_requested), which offers the NPC's quests, shop and activity.

@export var data: NpcData
@export var bob_speed: float = 2.0

var _time: float = 0.0

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var name_label: Label = $NameLabel
@onready var marker_label: Label = $MarkerLabel


func _ready() -> void:
	if data == null:
		push_error("Npc %s has no NpcData" % name)
		data = NpcData.new()
	sprite.self_modulate = data.tint
	sprite.play(&"idle_down")
	name_label.text = data.display_name
	QuestManager.changed.connect(refresh_marker)
	refresh_marker()


func npc_id() -> StringName:
	return data.id


func prompt() -> String:
	return "Talk to %s" % data.display_name


func interact(player: Player) -> void:
	Events.dialogue_requested.emit(player, data)


## "!" when the NPC has a quest to give, "?" when one of theirs is active.
func refresh_marker() -> void:
	var text: String = ""
	for quest: QuestData in QuestManager.quest_log.quests_from(data.id):
		var status: QuestLog.Status = QuestManager.quest_log.status_of(quest.id)
		if status == QuestLog.Status.ACTIVE:
			text = "?"
		elif status == QuestLog.Status.AVAILABLE and text == "":
			text = "!"
	marker_label.text = text


func _process(delta: float) -> void:
	_time += delta
	marker_label.position.y = -36.0 + sin(_time * bob_speed) * 1.5
