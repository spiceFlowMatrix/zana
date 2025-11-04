extends Node

signal srv_tick

@export var mob_scene: PackedScene
@export var websocket_url = "ws://localhost:5085/game"
var score

var socket = WebSocketPeer.new()
var handshake_complete = false;


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	new_game()
	if socket.get_ready_state() == WebSocketPeer.STATE_OPEN:
		socket.close()
		set_process(false)
	var err = socket.connect_to_url(websocket_url)
	if err == OK:
		print("Connecting to %s...", websocket_url)
		await get_tree().create_timer(2).timeout
		print("> Sending test packet")
		var handshake = {"protocol": "json", "version": 1}
		var msg = JSON.stringify(handshake) + char(0x1e)
		socket.send_text(msg)
		handshake_complete = true
	else:
		push_error("Unable to connect")
		set_process(false)


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	socket.poll()
	
	var state = socket.get_ready_state()
	
	if state == WebSocketPeer.STATE_OPEN:
		while socket.get_available_packet_count():
			var packet = socket.get_packet()
			if socket.was_string_packet():
				var packet_text = packet.get_string_from_utf8()
				var json_msg = JSON.parse_string(packet_text)
				if json_msg && json_msg.target && json_msg.target == "GameTick":
					srv_tick.emit(json_msg)
				print("< Got text data from server: %s" % packet_text)
			else:
				print("< Got binary data from server: %d bytes" % packet.size())
		if handshake_complete:
			var dto = {
				"type": 1,
				"target": "SendPlayerInput",
				"arguments": [
					1,
					1,
					{
						"moveUp": false,
						"moveDown": false,
						"moveLeft": false,
						"moveRight": false
					}
				]
			}
			#var moveRight = Input.is_action_pressed("move_right");
			dto.arguments[2].moveRight = Input.is_action_pressed("move_right");
			if dto.arguments[2].moveRight:
				print("test")
			dto.arguments[2].moveLeft = Input.is_action_pressed("move_left");
			dto.arguments[2].moveUp = Input.is_action_pressed("move_up");
			dto.arguments[2].moveDown = Input.is_action_pressed("move_down");
			
			var dto_text = JSON.stringify(dto) + char(0x1e);
			socket.send_text(dto_text)
	elif state == WebSocketPeer.STATE_CLOSING:
		pass
		
	elif state == WebSocketPeer.STATE_CLOSED:
		var code = socket.get_close_code()
		print("WebSocket closed with code: %d. Clean: %s" % [code, code != 1])
		set_process(false)
	



func game_over() -> void:
	$ScoreTimer.stop()
	$MobTimer.stop()
	
	$HUD.show_game_over()
	
	$Music.stop()
	$DeathSound.play()
	
func new_game():
	score = 0
	$Player.start($StartPosition.position)
	$StartTimer.start()
	
	$HUD.update_score(score)
	$HUD.show_message("Get Ready")
	get_tree().call_group("mobs", "queue_free")
	
	$Music.play()


func _on_mob_timer_timeout() -> void:
	#var mob = mob_scene.instantiate()
	#
	#var mob_spawn_location = $MobPath/MobSpawnLocation
	#mob_spawn_location.progress_ratio = randf()
	#
	#mob.position = mob_spawn_location.position
	#
	#var direction = mob_spawn_location.rotation + PI / 2
	#
	#direction += randf_range(-PI / 4, PI / 4)
	#mob.rotation = direction
	#
	#var velocity = Vector2(randf_range(150.0, 250.0), 0.0)
	#mob.linear_velocity = velocity.rotated(direction)
	#
	#add_child(mob)
	pass


func _on_score_timer_timeout() -> void:
	score += 1
	$HUD.update_score(score)


func _on_start_timer_timeout() -> void:
	$MobTimer.start()
	$ScoreTimer.start()
