class_name TouchScroll
extends ScrollContainer
## A scroll list made for fingers:
##   - drag anywhere in it (even starting on a button) and it follows 1:1
##   - flick it and it keeps gliding, slowing to a stop
##   - a drag never counts as pressing the button it started on: `dragged`
##     stays true until the release has been handled, so buttons check it
##   - a real mouse can drag it too; the wheel and keyboard focus still work
## Godot's own drag-scrolling only runs on touchscreen devices and loses drags
## that start on a button, so this handles the gesture itself.

## Movement (px) before a press turns into a scroll. Below it, it's a tap.
const DRAG_START := 6.0
## How quickly a flick slows down (per second).
const FRICTION := 5.0
const MIN_SPEED := 15.0
## Fastest glide (px/s), and how long the finger may rest before lifting and
## still count as a flick.
const MAX_SPEED := 2500.0
const FLICK_WINDOW_MS := 90

## True while (and just after) the current press is a scroll, not a tap.
var dragged := false
var velocity := 0.0

var _pressing := false
var _start := Vector2.ZERO
var _from := 0.0
var _pos := 0.0
var _last_y := 0.0
var _last_ms := 0


func _ready() -> void:
	follow_focus = true
	horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	# Godot's own touch drag-scroll would move the list a second time.
	scroll_deadzone = 1000000
	get_viewport().gui_focus_changed.connect(_on_focus_changed)


## Keyboard / gamepad: whatever gets focus inside the list is scrolled into view.
func _on_focus_changed(c: Control) -> void:
	if is_visible_in_tree() and is_ancestor_of(c):
		ensure_control_visible(c)


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if event is InputEventScreenTouch:
		var t := event as InputEventScreenTouch
		if t.index == 0:
			if t.pressed:
				_press(t.position)
			else:
				_release()
	elif event is InputEventScreenDrag:
		var d := event as InputEventScreenDrag
		if d.index == 0:
			_move(d.position)
	elif event is InputEventMouseButton and event.device != InputEvent.DEVICE_ID_EMULATION:
		# Real mouse only: touches already arrive above, and Godot also turns
		# them into "emulated" mouse events that must not be counted twice.
		var b := event as InputEventMouseButton
		if b.button_index == MOUSE_BUTTON_LEFT:
			if b.pressed:
				_press(b.position)
			else:
				_release()
	elif event is InputEventMouseMotion and event.device != InputEvent.DEVICE_ID_EMULATION:
		var m := event as InputEventMouseMotion
		if _pressing:
			_move(m.position)


func _press(at: Vector2) -> void:
	dragged = false
	velocity = 0.0
	_pressing = get_global_rect().has_point(at)
	_start = at
	_from = scroll_vertical
	_pos = scroll_vertical
	_last_y = at.y
	_last_ms = Time.get_ticks_msec()


## The list follows the finger exactly; the flick speed is measured from the
## finger's own recent movement (smoothed), not from the event.
func _move(at: Vector2) -> void:
	if not _pressing:
		return
	var dy := at.y - _start.y
	if not dragged and absf(dy) > DRAG_START:
		dragged = true
	if dragged:
		_pos = clampf(_from - dy, 0.0, _max_scroll())
		scroll_vertical = roundi(_pos)
		var now := Time.get_ticks_msec()
		var dt := maxf(float(now - _last_ms) / 1000.0, 1.0 / 240.0)
		var v := clampf(-(at.y - _last_y) / dt, -MAX_SPEED, MAX_SPEED)
		velocity = lerpf(velocity, v, 0.6)
		_last_ms = now
	_last_y = at.y


func _release() -> void:
	if not _pressing:
		return
	_pressing = false
	if Time.get_ticks_msec() - _last_ms > FLICK_WINDOW_MS:
		velocity = 0.0   # the finger stopped before lifting: no glide
	if dragged:
		# Buttons see this release after us (and emit `pressed`); they check
		# `dragged` to ignore it. Clear it once that has happened.
		_clear_drag.call_deferred()


func _clear_drag() -> void:
	dragged = false


func _process(delta: float) -> void:
	if _pressing:
		return
	if absf(velocity) < MIN_SPEED:
		velocity = 0.0
		return
	_pos = clampf(_pos + velocity * delta, 0.0, _max_scroll())
	scroll_vertical = roundi(_pos)
	velocity *= exp(-FRICTION * delta)
	if _pos <= 0.0 or _pos >= _max_scroll():
		velocity = 0.0


func _max_scroll() -> float:
	var bar := get_v_scroll_bar()
	return maxf(0.0, bar.max_value - bar.page)
