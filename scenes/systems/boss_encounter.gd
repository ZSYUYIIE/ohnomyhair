extends Node2D
## The finale: every chapter's trick is a way to daze the assistant, one more per phase.
##   1 - parry its scissors back (ch. 2) or let its charge stick in the gel by a ledge (ch. 1)
##   2 - also the valves on the ledges (ch. 3): dash one and its shower pours - water
##       shorts the robot out if it stands under it; backup robots drop (ch. 4: whip them
##       into the dye gutters)
##   3 - also the ceiling bell (ch. 2): toss a caught scissor up to ring it and the
##       robot stops dead to listen
## Each phase opens with a pair of growth tonics. All clocks belong to the room, so
## restart/pause/inactive-room behaviour is inherited.

## The arena, in room pixels: floor line, middle, and the two shower lanes beside it.
const FLOOR := 480.0
const CENTRE := 480.0
const SHOWER_LANES := [208.0, 688.0]
## How long a valve makes its shower pour, and how long until it turns again.
const POUR_TIME := 2.5
const VALVE_REST := 5.0
## The bell can ring again this long after it rang.
const BELL_REARM := 8.0
const BELL_DAZE := 3.5
const HINTS := {
	1: "Parry its scissors back, or let it crash.\nDizzy? Jump on its head - or dash into it.",
	2: "Dash a valve: water shorts it out.\nWhip the backup into the dye.",
	3: "Toss a caught scissor at the bell:\nit stops to listen.",
}

var boss: BarberBot
var backup: WaveArena
var showers: Array[ShowerHead] = []
var valves: Array[WaterValve] = []
var bell: HitSwitch
var dryer: HairDryer
var tonics: Array[GrowthTonic] = []
var _refill := 12.0
var _grace := 0.0
var _bell_wait := 0.0
var _stopped := false


func _ready() -> void:
	boss = get_parent().get_node("BarberBot")
	backup = get_parent().get_node("Backup")
	boss.phase_changed.connect(_phase_changed)
	boss.defeated.connect(_stop)
	for x in SHOWER_LANES:
		var shower := ShowerHead.new()
		shower.position = Vector2(x, 64)
		shower.size = Vector2(64, FLOOR - 64.0)
		shower.off_time = 4.0
		shower.on_time = 2.0
		shower.warn_time = 0.6
		shower.active = false   # only a valve makes it pour
		add_child(shower)
		showers.append(shower)
	for i in 2:
		var valve := get_parent().get_node_or_null(["LeftValve", "RightValve"][i]) as WaterValve
		if valve == null: continue
		valve.stop_time = POUR_TIME
		valve.cooldown = VALVE_REST
		valve.enabled = false
		valve.pipe_to(showers[i], "pour")
		valves.append(valve)
	bell = get_parent().get_node_or_null("CeilingBell") as HitSwitch
	if bell:
		bell.pressed = true   # hung up in phase 3
		bell.hide()
		bell.activated.connect(_on_bell)
	dryer = HairDryer.new()
	dryer.position = Vector2(CENTRE - 32.0, FLOOR - 144.0)
	dryer.size = Vector2(64, 144)
	add_child(dryer)
	_set_hint(1)


func _phase_changed(number: int) -> void:
	if _stopped: return
	_grace = 1.8
	_refill = 12.0 if number == 2 else 9.0
	backup.start_next()
	_set_hint(number)
	_place_tonics()
	if number >= 2:
		for valve in valves: valve.enabled = true
	if number >= 3 and bell:
		bell.show()
		bell.rearm()


func _set_hint(number: int) -> void:
	var hint := get_parent().get_node_or_null("Hint7") as Label
	if hint: hint.text = HINTS[number]


## A pair of growth tonics either side of the middle, clear of the robot.
func _place_tonics() -> void:
	for side in [-1.0, 1.0]:
		var tonic := GrowthTonic.new()
		tonic.position = Vector2(CENTRE + side * 224.0, FLOOR - 28.0)
		add_child(tonic)
		tonics.append(tonic)
	Sound.play("tonic", 0.0)


func _on_bell() -> void:
	if _stopped: return
	boss.daze(BELL_DAZE)
	_bell_wait = BELL_REARM


func _physics_process(delta: float) -> void:
	if _stopped: return
	if not is_instance_valid(boss) or boss.hp <= 0:
		_stop()
		return
	_grace = maxf(0, _grace - delta)
	if _bell_wait > 0.0:
		_bell_wait -= delta
		if _bell_wait <= 0.0 and bell and bell.visible:
			bell.rearm()
	var resting := boss.state in [BarberBot.State.DAZED, BarberBot.State.HURT, BarberBot.State.DEAD]
	if boss.phase() >= 2 and not resting and _grace <= 0:
		_refill -= delta
		if _refill <= 0:
			var minimum := 2 if boss.phase() == 2 else 3
			if backup.robots_left() < minimum: backup.reinforce()
			_refill = 12.0 if boss.phase() == 2 else 9.0


func _stop() -> void:
	if _stopped: return
	_stopped = true
	for shower in showers:
		shower.active = false
		shower.queue_redraw()
	for valve in valves: valve.enabled = false
	backup.scrap_all()
	var hint := get_parent().get_node_or_null("Hint7")
	if hint: hint.hide()
	for projectile in get_tree().get_nodes_in_group("scissors"):
		if projectile.get_parent() == get_parent(): projectile.queue_free()
