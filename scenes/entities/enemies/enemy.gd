extends CharacterBody2D

signal died(exp: int)

enum State {IDLE, CHASE, RETURN, ATTACK, DEAD}

@export_category("Stats")
@export var speed: int = 128
@export var hitpoints:int = 180
@export var attack_damage: int = 10
@export var attack_speed: float = 1.0
@export var aggro_range: float = 256.0
@export var attack_range: float = 80.0
@export var exp_reward: int = 600

@export_category("Related Scenes")
@export var death_packed: PackedScene
var can_move: bool = false
var state: State = State.IDLE

@onready var spawn_point: Vector2 = global_position
@onready var animation_tree: AnimationTree = $AnimationTree
@onready var animation_playback: AnimationNodeStateMachinePlayback = $AnimationTree["parameters/playback"]
@onready var player: CharacterBody2D = get_tree().get_first_node_in_group("Player")
@onready var nav_agent: NavigationAgent2D = $NavigationAgent2D


func _ready() -> void:
	animation_tree.set_active(true)


func _physics_process(_delta: float) -> void:
	if not is_instance_valid(player):
		player = get_tree().get_first_node_in_group("Player")
		if not is_instance_valid(player):
			return
	if state == State.DEAD:
		return
	if state == State.ATTACK:
		return
	if distance_to_player() <= attack_range:
		state = State.ATTACK
		attack()
	elif distance_to_player() <= aggro_range:
		state = State.CHASE
		move()
	elif global_position.distance_to(spawn_point) > 32:
		state = State.RETURN
		move()
	elif state != State.IDLE:
		state = State.IDLE
		update_animation()
		

func distance_to_player() -> float:
	return global_position.distance_to(player.global_position)


func move() -> void:
	if NavigationServer2D.map_get_iteration_id(nav_agent.get_navigation_map()) == 0:
		can_move = false
		return

	# 只在目标移动超过阈值时才重设，避免每帧清空路径
	var goal: Vector2 = player.global_position if state == State.CHASE else spawn_point
	if nav_agent.target_position.distance_to(goal) > 8.0:
		nav_agent.target_position = goal

	if nav_agent.is_navigation_finished():
		can_move = false
		return

	can_move = true
	var next_path_position: Vector2 = nav_agent.get_next_path_position()
	var new_velocity: Vector2 = global_position.direction_to(next_path_position) * speed

	nav_agent.set_velocity(new_velocity)   # 只提交请求，移动交给回调

	if new_velocity.x < -0.01:
		$Sprite2D.flip_h = true
	elif new_velocity.x > 0.01:
		$Sprite2D.flip_h = false

	update_animation()


func _on_navigation_agent_2d_velocity_computed(safe_velocity: Vector2) -> void:
	if not can_move or (state != State.CHASE and state != State.RETURN):
		velocity = Vector2.ZERO
		return
	velocity = safe_velocity
	move_and_slide()

func update_animation() -> void:
	match state:
		State.IDLE:
			animation_playback.travel("idle")
		State.CHASE:
			animation_playback.travel("run")
		State.RETURN:
			animation_playback.travel("run")
		State.ATTACK:
			animation_playback.travel("attack")


func attack() -> void:
	var player_pos: Vector2 = player.global_position
	var attack_dir: Vector2 = (player_pos - global_position).normalized()
	$Sprite2D.flip_h = attack_dir.x < 0 and abs(attack_dir.x) >= abs(attack_dir.y)
	animation_tree.set("parameters/attack/BlendSpace2D/blend_position", attack_dir)
	update_animation()
	
	await get_tree().create_timer(attack_speed).timeout
	state = State.IDLE


func take_damage(damage_taken: int) -> void:
	hitpoints -= damage_taken
	if hitpoints <= 0:
		death()


func death() -> void:
	died.emit(exp_reward)
	var death_scene: Node2D = death_packed.instantiate()
	death_scene.position = global_position + Vector2(0.0,-32.0)
	%Effects.add_child(death_scene)
	queue_free()


func _on_hit_box_area_entered(area: Area2D) -> void:
	area.owner.take_damage(attack_damage)
	print("enemy attacking")
