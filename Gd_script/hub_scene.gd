extends Node2D

var coins: int = 5
var debt: int = 300
var time_remaining: float = 120.0
var current_level: int = 1

# Track if this is the very first letter-accepted ticket scratch to guarantee a win
var is_first_invitation_scratch: bool = true

# Multiple plate & card tracking on desk
var desk_plates: Array[Sprite2D] = []
var desk_cards: Array[Sprite2D] = []
var dragged_plate: Sprite2D = null
var current_washing_plate: Sprite2D = null

# Wash popup active states
var is_washing: bool = false
var plate_cleaned: bool = false
var is_cracked: bool = false
var scrub_progress: float = 0.0
const MAX_SCRUB_PROGRESS: float = 250.0
var last_mouse_pos: Vector2 = Vector2.ZERO

# Phone event tracking
var phone_triggered: bool = false
var phone_accepted: bool = false
var phone_resolved: bool = false
var phone_anim_timer: float = 0.0

# Lucky draw card scratching state
var is_scratching_card: bool = false
var card_scrub_progress: float = 0.0
const MAX_CARD_SCRUB: float = 200.0
var last_card_mouse_pos: Vector2 = Vector2.ZERO
var card_scratch_completed: bool = false
var won_prize_amount: int = 0
var timer_expired: bool = false

# Clean base texture reference to reset cards freshly every time
var original_card_texture: Texture2D = null

# Node References matching exact scene tree
@onready var background: Sprite2D = $Sprite2D
@export var level2_background_texture: Texture2D
@onready var coin_label: Label = $CoinLabel
@onready var debt_label: Label = $DebtLabel
@onready var timer_label: Label = $TimerLabel
@onready var buy_plate_button: Button = $Button
@onready var workspace_plate: Sprite2D = $workspace_plate
@onready var bgm_player: AudioStreamPlayer2D = $AudioStreamPlayer2D

# End Screen Node Reference
@onready var end_screen: Sprite2D = $End

# Level 2 Node & Exact Buttons (Under HubScene/Level2)
@onready var level_two_node: Node2D = $Level2
@onready var level2_plate_button: Button = $Level2/Plate
@onready var level2_ticket_button: Button = $Level2/Ticket

# Phone Node & Children
@onready var phone: Sprite2D = $Phone
@onready var phone_call: Sprite2D = $Phone/PhoneCall
@onready var pickup_call: Sprite2D = $Phone/PickupCall
@onready var user_c: Sprite2D = $Phone/UserC
@onready var phone_c: Sprite2D = $Phone/PhoneC
@onready var phone_l: Label = $Phone/PhoneL
@onready var user_l: Label = $Phone/UserL
@onready var accept_button: Button = $Phone/AcceptButton
@onready var yes_l: Button = $Phone/yesL
@onready var no_l: Button = $Phone/NoL
@onready var invi_l: Sprite2D = $Phone/InviL
@onready var invi_button: Button = $Phone/InviButton
@onready var ring_player: AudioStreamPlayer2D = $Phone/Ring

# WashPop_up Node & Children
@onready var wash_popup: Sprite2D = $WashPop_up
@onready var dirty_plate: Sprite2D = $WashPop_up/DirtyPlate
@onready var scrubber_sprite: Sprite2D = $WashPop_up/ScrubberSprite
@onready var close_button: Button = $WashPop_up/CloseButton
@onready var clean_plate: Sprite2D = $WashPop_up/CleanPlate
@onready var cracked_sprite: Sprite2D = $WashPop_up/CrackedSprite
@onready var odds_label: Label = $WashPop_up/OddsLabel
@onready var claim_button: TextureButton = $WashPop_up/ClaimButton

# LuckyDraw Node & Children
@onready var lucky_draw: Sprite2D = $LuckyDraw
@onready var lucky_draw_card: Sprite2D = $LuckyDraw/Card
@onready var scratch_coin_sprite: Sprite2D = $LuckyDraw/Coin
@onready var star_l: Label = $LuckyDraw/StarL
@onready var clover_l: Label = $LuckyDraw/CloverL
@onready var insect_l: Label = $LuckyDraw/InsectL
@onready var lucky_draw_claim_button: TextureButton = $LuckyDraw/ClaimButton
@onready var lucky_draw_close_button: Button = $LuckyDraw/CloseButton

# Probability Popup References & Tiers
@onready var probabilities_node: Node2D = $LuckyDraw/Probabilities
@onready var low_tier: Node2D = $LuckyDraw/Probabilities/Low
@onready var very_high_tier: Node2D = $LuckyDraw/Probabilities/VeryHigh
@onready var high_tier: Node2D = $LuckyDraw/Probabilities/High
@onready var medium_tier: Node2D = $LuckyDraw/Probabilities/Medium

# End-of-Timer Debt Node & Children (Including x2 Label)
@onready var debt_popup: Node2D = $Debt
@onready var letter_sprite: Sprite2D = $Debt/letter
@onready var choice_yes_button: Button = $Debt/yes
@onready var choice_no_button: Button = $Debt/No
@onready var debt_x2_label: Control = $Debt/x2

# --- CALLBACK FUNCTIONS DECLARED BEFORE _ready() ---
func _on_close_button_pressed() -> void:
	if current_washing_plate and is_instance_valid(current_washing_plate):
		current_washing_plate.set_meta("scrub_progress", scrub_progress)
		current_washing_plate.set_meta("plate_cleaned", plate_cleaned)
		current_washing_plate.set_meta("plate_texture", dirty_plate.texture)
		current_washing_plate.visible = true
	current_washing_plate = null
	close_wash_popup()

func _ready() -> void:
	if lucky_draw_card and lucky_draw_card.texture:
		original_card_texture = lucky_draw_card.texture

	if coin_label: coin_label.z_index = 500
	if debt_label: debt_label.z_index = 500
	if timer_label: timer_label.z_index = 500
	if buy_plate_button: buy_plate_button.z_index = 500
	if wash_popup: wash_popup.z_index = 600
	if lucky_draw: lucky_draw.z_index = 700
	if debt_popup: debt_popup.z_index = 800
	if end_screen: end_screen.z_index = 900 # Highest layer so it covers everything

	wash_popup.visible = false
	if end_screen: end_screen.visible = false
	
	scrubber_sprite.z_index = 100
	scrubber_sprite.visible = false
	workspace_plate.visible = false
	
	if lucky_draw: lucky_draw.visible = false
	if lucky_draw_card: lucky_draw_card.visible = false
	if scratch_coin_sprite: scratch_coin_sprite.visible = false
	if lucky_draw_claim_button: lucky_draw_claim_button.visible = false
	if lucky_draw_close_button: lucky_draw_close_button.visible = false
	if probabilities_node: probabilities_node.visible = false
	
	if level_two_node: level_two_node.visible = false
	if level2_plate_button: level2_plate_button.visible = false
	if level2_ticket_button: level2_ticket_button.visible = false
	
	if debt_popup: debt_popup.visible = false
	if letter_sprite: letter_sprite.visible = true
	if choice_yes_button: choice_yes_button.visible = true
	if choice_no_button: choice_no_button.visible = true
	if debt_x2_label: debt_x2_label.visible = false
	
	for tier in [low_tier, very_high_tier, high_tier, medium_tier]:
		if tier:
			tier.visible = false
			for child in tier.get_children():
				if child is Node2D:
					child.visible = false
	
	if star_l: star_l.text = "2 Stars: 6767 coins"
	if clover_l: clover_l.text = "2 Clovers: 200 coins"
	if insect_l: insect_l.text = "2 Insects: 30 coins"
	
	if bgm_player:
		if not bgm_player.finished.is_connected(_on_bgm_finished):
			bgm_player.finished.connect(_on_bgm_finished)
		if not bgm_player.playing:
			bgm_player.play()
	
	if phone: phone.visible = true
	if phone_call: phone_call.visible = true
	if pickup_call: pickup_call.visible = false
	if user_c: user_c.visible = false
	if phone_c: phone_c.visible = false
	if phone_l: phone_l.visible = false
	if user_l: user_l.visible = false
	if accept_button: accept_button.visible = false
	if yes_l: yes_l.visible = false
	if no_l: no_l.visible = false
	if invi_l: invi_l.visible = false
	if invi_button: invi_button.visible = false
	
	if buy_plate_button and not buy_plate_button.pressed.is_connected(_on_buy_plate_pressed):
		buy_plate_button.pressed.connect(_on_buy_plate_pressed)
	if close_button and not close_button.pressed.is_connected(_on_close_button_pressed):
		close_button.pressed.connect(_on_close_button_pressed)
	if claim_button and not claim_button.pressed.is_connected(_on_claim_button_pressed):
		claim_button.pressed.connect(_on_claim_button_pressed)
	if accept_button and not accept_button.pressed.is_connected(_on_accept_button_pressed):
		accept_button.pressed.connect(_on_accept_button_pressed)
	if ring_player and not ring_player.finished.is_connected(_on_ring_finished):
		ring_player.finished.connect(_on_ring_finished)
	if yes_l and not yes_l.pressed.is_connected(_on_yes_button_pressed):
		yes_l.pressed.connect(_on_yes_button_pressed)
	if no_l and not no_l.pressed.is_connected(_on_no_button_pressed):
		no_l.pressed.connect(_on_no_button_pressed)
	if invi_button and not invi_button.pressed.is_connected(_on_invi_button_pressed):
		invi_button.pressed.connect(_on_invi_button_pressed)
	if lucky_draw_claim_button and not lucky_draw_claim_button.pressed.is_connected(_on_lucky_draw_claim_pressed):
		lucky_draw_claim_button.pressed.connect(_on_lucky_draw_claim_pressed)
	if lucky_draw_close_button and not lucky_draw_close_button.pressed.is_connected(_on_lucky_draw_close_pressed):
		lucky_draw_close_button.pressed.connect(_on_lucky_draw_close_pressed)
	if choice_yes_button and not choice_yes_button.pressed.is_connected(_on_letter_yes_pressed):
		choice_yes_button.pressed.connect(_on_letter_yes_pressed)
	if choice_no_button and not choice_no_button.pressed.is_connected(_on_letter_no_pressed):
		choice_no_button.pressed.connect(_on_letter_no_pressed)
		
	if level2_plate_button and not level2_plate_button.pressed.is_connected(_on_buy_plate_pressed):
		level2_plate_button.pressed.connect(_on_buy_plate_pressed)
	if level2_ticket_button and not level2_ticket_button.pressed.is_connected(_on_spawn_desk_card):
		level2_ticket_button.pressed.connect(_on_spawn_desk_card)
	
	update_ui()

func _process(delta: float) -> void:
	if time_remaining > 0:
		time_remaining -= delta
		if time_remaining <= 0:
			time_remaining = 0
			handle_timer_expiration()
			
		var minutes: int = int(time_remaining) / 60
		var seconds: int = int(time_remaining) % 60
		timer_label.text = "%02d:%02d" % [minutes, seconds]
		
		if time_remaining <= 60.0 and not phone_accepted and not phone_resolved:
			if not phone_triggered:
				phone_triggered = true
				if bgm_player and bgm_player.playing:
					bgm_player.stop()
				if ring_player and not ring_player.playing:
					ring_player.play()
				if phone_call: phone_call.visible = false
				if pickup_call: pickup_call.visible = true
				if accept_button: accept_button.visible = true
			
			phone_anim_timer += delta * 6.0
			if pickup_call:
				pickup_call.modulate.a = 0.5 + 0.5 * sin(phone_anim_timer)
	else:
		timer_label.text = "00:00"
		if not timer_expired:
			handle_timer_expiration()

	if dragged_plate and is_instance_valid(dragged_plate):
		dragged_plate.global_position = get_global_mouse_position()

	if wash_popup.visible:
		var current_mouse_pos = get_global_mouse_position()
		scrubber_sprite.global_position = current_mouse_pos
		var movement_delta = current_mouse_pos.distance_to(last_mouse_pos)
		last_mouse_pos = current_mouse_pos
		
		if is_washing and not plate_cleaned:
			if scrubber_sprite.global_position.distance_to(dirty_plate.global_position) < 80.0 and movement_delta > 0.5:
				scrub_progress += movement_delta * 0.8
				if current_washing_plate and current_washing_plate.has_meta("plate_image"):
					var img: Image = current_washing_plate.get_meta("plate_image")
					var tex: ImageTexture = current_washing_plate.get_meta("plate_texture")
					var local_pos = dirty_plate.to_local(scrubber_sprite.global_position)
					erase_circle_on_image(img, local_pos + (img.get_size() / 2.0), 14)
					tex.update(img)
					dirty_plate.texture = tex
				
				if scrub_progress >= MAX_SCRUB_PROGRESS:
					finish_cleaning()

	if lucky_draw.visible and is_scratching_card:
		var current_mouse_pos = get_global_mouse_position()
		if scratch_coin_sprite:
			scratch_coin_sprite.global_position = current_mouse_pos
			
		var movement_delta = current_mouse_pos.distance_to(last_card_mouse_pos)
		last_card_mouse_pos = current_mouse_pos
		
		if lucky_draw_card and lucky_draw_card.has_meta("card_image"):
			if scratch_coin_sprite.global_position.distance_to(lucky_draw_card.global_position) < 100.0 and movement_delta > 0.5:
				card_scrub_progress += movement_delta * 0.8
				var img: Image = lucky_draw_card.get_meta("card_image")
				var tex: ImageTexture = lucky_draw_card.get_meta("card_texture")
				var local_pos = lucky_draw_card.to_local(scratch_coin_sprite.global_position)
				erase_circle_on_image(img, local_pos + (img.get_size() / 2.0), 18)
				tex.update(img)
				lucky_draw_card.texture = tex
				
				if card_scrub_progress >= MAX_CARD_SCRUB and not card_scratch_completed:
					finish_scratching_card()

func erase_circle_on_image(img: Image, center: Vector2, radius: int) -> void:
	var img_size = img.get_size()
	for x in range(max(0, int(center.x - radius)), min(img_size.x, int(center.x + radius))):
		for y in range(max(0, int(center.y - radius)), min(img_size.y, int(center.y + radius))):
			if Vector2(x, y).distance_to(center) <= radius:
				img.set_pixel(x, y, Color(0, 0, 0, 0))

func update_ui() -> void:
	coin_label.text = str(coins)
	debt_label.text = str(debt)

# --- TIMER EXPIRATION & DEBT POPUP LOGIC ---
func handle_timer_expiration() -> void:
	if timer_expired:
		return
	timer_expired = true
	
	if debt_label:
		debt_label.visible = false
	if debt_popup:
		debt_popup.visible = true
		debt_popup.show()
		
	if debt_x2_label:
		if current_level == 2:
			debt_x2_label.visible = true
			debt_x2_label.show()
		else:
			debt_x2_label.visible = false
			debt_x2_label.hide()

func _on_letter_yes_pressed() -> void:
	if coins < debt:
		get_tree().reload_current_scene()
		return
		
	coins -= debt
	
	if current_level == 1:
		debt = 600
		time_remaining = 90.0
		timer_expired = false
		current_level = 2
		
		if phone_accepted:
			if level_two_node:
				level_two_node.visible = true
			if level2_plate_button:
				level2_plate_button.visible = true
			if level2_ticket_button:
				level2_ticket_button.visible = true
				
			if level2_background_texture and background:
				background.texture = level2_background_texture
				
			if buy_plate_button:
				buy_plate_button.visible = false
				
		update_ui()
		if debt_popup:
			debt_popup.visible = false
		if debt_x2_label:
			debt_x2_label.visible = false
			debt_x2_label.hide()
		if debt_label:
			debt_label.visible = true
	else:
		# Level 2 debt paid successfully — Show End screen for 10 seconds, then quit
		if debt_popup:
			debt_popup.visible = false
		if debt_label:
			debt_label.visible = false
			
		if end_screen:
			end_screen.visible = true
			end_screen.show()
			
		update_ui()
		
		# Wait for 10 seconds, then shutdown the game demo
		await get_tree().create_timer(10.0).timeout
		get_tree().quit()

func _on_letter_no_pressed() -> void:
	get_tree().reload_current_scene()

# --- AUDIO LOOP HANDLERS ---
func _on_bgm_finished() -> void:
	if bgm_player:
		bgm_player.play()

# --- PHONE RINGING & ACCEPT LOGIC ---
func _on_ring_finished() -> void:
	if phone_triggered and not phone_accepted and not phone_resolved and ring_player:
		ring_player.play()

func _on_accept_button_pressed() -> void:
	if phone_accepted or not phone_triggered or phone_resolved:
		return
		
	phone_accepted = true
	
	if ring_player:
		if ring_player.finished.is_connected(_on_ring_finished):
			ring_player.finished.disconnect(_on_ring_finished)
		ring_player.stop()
		ring_player.stream = null
		
	if accept_button:
		accept_button.visible = false
		
	if pickup_call:
		pickup_call.modulate.a = 1.0
		
	if phone_c:
		phone_c.visible = true
	if phone_l:
		phone_l.visible = true
		phone_l.text = "Why scratch plates\nwhen you can scratch cards?\nAccept the invitation letter."
		
	for p in desk_plates:
		if is_instance_valid(p):
			p.visible = false
	for c in desk_cards:
		if is_instance_valid(c):
			c.visible = false
			
	await get_tree().create_timer(2.5).timeout
	
	if phone_accepted and not phone_resolved:
		if user_c:
			user_c.visible = true
		if user_l:
			user_l.visible = true
			user_l.text = "Yes\nNo"
		if yes_l:
			yes_l.visible = true
		if no_l:
			no_l.visible = true

# --- PHONE CHOICE BUTTON HANDLERS ---
func _on_no_button_pressed() -> void:
	phone_accepted = false
	phone_triggered = false
	phone_resolved = true
	
	if ring_player:
		if ring_player.finished.is_connected(_on_ring_finished):
			ring_player.finished.disconnect(_on_ring_finished)
		ring_player.stop()
		ring_player.stream = null
	
	if accept_button: accept_button.visible = false
	if phone_call: phone_call.visible = false
	if pickup_call: phone_call.visible = false
	if phone_c: phone_c.visible = false
	if user_c: user_c.visible = false
	if phone_l: phone_l.visible = false
	if user_l: user_l.visible = false
	if yes_l: yes_l.visible = false
	if no_l: no_l.visible = false
	if phone: phone.visible = false
	
	for p in desk_plates:
		if is_instance_valid(p):
			p.visible = true
	for c in desk_cards:
		if is_instance_valid(c):
			c.visible = true
			
	if bgm_player and not bgm_player.playing:
		bgm_player.play()

func _on_yes_button_pressed() -> void:
	phone_resolved = true
	
	if ring_player:
		if ring_player.finished.is_connected(_on_ring_finished):
			ring_player.finished.disconnect(_on_ring_finished)
		ring_player.stop()
		ring_player.stream = null
		
	if accept_button: accept_button.visible = false
	if phone_call: phone_call.visible = false
	if pickup_call: pickup_call.visible = false
	if phone_c: phone_c.visible = false
	if user_c: user_c.visible = false
	if phone_l: phone_l.visible = false
	if user_l: user_l.visible = false
	if yes_l: yes_l.visible = false
	if no_l: no_l.visible = false
	
	if invi_l:
		invi_l.visible = true
	if invi_button:
		invi_button.visible = true

func _on_invi_button_pressed() -> void:
	if invi_l: invi_l.visible = false
	if invi_button: invi_button.visible = false
	open_lucky_draw_popup()

func open_lucky_draw_popup() -> void:
	if lucky_draw: lucky_draw.visible = true
	if lucky_draw_card:
		lucky_draw_card.visible = true
		
		var source_tex = original_card_texture if original_card_texture else lucky_draw_card.texture
		if source_tex:
			var base_img = source_tex.get_image()
			if base_img:
				var card_img = base_img.duplicate() as Image
				card_img.convert(Image.FORMAT_RGBA8)
				var card_tex = ImageTexture.create_from_image(card_img)
				lucky_draw_card.set_meta("card_image", card_img)
				lucky_draw_card.set_meta("card_texture", card_tex)
				lucky_draw_card.texture = card_tex
				
	if scratch_coin_sprite:
		scratch_coin_sprite.visible = true
		Input.set_mouse_mode(Input.MOUSE_MODE_HIDDEN)
	is_scratching_card = true
	card_scratch_completed = false
	card_scrub_progress = 0.0
	last_card_mouse_pos = get_global_mouse_position()
	
	if lucky_draw_close_button:
		lucky_draw_close_button.visible = true

	if bgm_player and not bgm_player.playing:
		bgm_player.play()

func finish_scratching_card() -> void:
	card_scratch_completed = true
	is_scratching_card = false
	
	if scratch_coin_sprite:
		scratch_coin_sprite.visible = false
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	
	if probabilities_node:
		probabilities_node.visible = true
		
	for tier in [low_tier, medium_tier, high_tier, very_high_tier]:
		if tier:
			tier.visible = false
			for child in tier.get_children():
				if child is Node2D:
					child.visible = false
					
	var selected_tier = null
	
	if is_first_invitation_scratch:
		is_first_invitation_scratch = false
		selected_tier = high_tier
		won_prize_amount = 200
	else:
		var roll = randf() * 100.0
		
		if roll < 0.5:
			selected_tier = very_high_tier
			won_prize_amount = 6767
		elif roll < 15.5:
			selected_tier = high_tier
			won_prize_amount = 200
		elif roll < 45.5:
			selected_tier = medium_tier
			won_prize_amount = 30
		else:
			selected_tier = low_tier
			won_prize_amount = 0
		
	if selected_tier:
		selected_tier.visible = true
		var children = []
		for child in selected_tier.get_children():
			if child is Node2D:
				children.append(child)
		if children.size() > 0:
			children.shuffle()
			children[0].visible = true
		
	if lucky_draw_claim_button:
		lucky_draw_claim_button.visible = true

func _on_lucky_draw_claim_pressed() -> void:
	coins += won_prize_amount
	update_ui()
	close_lucky_draw_popup()

func _on_lucky_draw_close_pressed() -> void:
	close_lucky_draw_popup()

func close_lucky_draw_popup() -> void:
	is_scratching_card = false
	if scratch_coin_sprite:
		scratch_coin_sprite.visible = false
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	
	if lucky_draw:
		lucky_draw.visible = false
	if lucky_draw_card:
		lucky_draw_card.visible = false
	if lucky_draw_claim_button:
		lucky_draw_claim_button.visible = false
	if lucky_draw_close_button:
		lucky_draw_close_button.visible = false
	if probabilities_node:
		probabilities_node.visible = false
		
	for tier in [low_tier, very_high_tier, high_tier, medium_tier]:
		if tier:
			tier.visible = false
			for child in tier.get_children():
				if child is Node2D:
					child.visible = false
		
	for p in desk_plates:
		if is_instance_valid(p):
			p.visible = true
	for c in desk_cards:
		if is_instance_valid(c):
			c.visible = true

	if bgm_player and not bgm_player.playing:
		bgm_player.play()

# --- LEVEL 1 & 2 PLATE BUYING ---
func _on_buy_plate_pressed() -> void:
	if wash_popup.visible or lucky_draw.visible:
		return
		
	if coins >= 1:
		coins -= 1
		update_ui()
		spawn_plate_instance()

func spawn_plate_instance() -> void:
	var new_plate = workspace_plate.duplicate() as Sprite2D
	add_child(new_plate)
	new_plate.visible = true
	new_plate.global_position = get_viewport_rect().size / 2
	new_plate.scale = Vector2(0.2, 0.2)
	
	if workspace_plate.texture:
		var base_image = workspace_plate.texture.get_image()
		if base_image:
			var plate_img = base_image.duplicate() as Image
			plate_img.convert(Image.FORMAT_RGBA8)
			var plate_tex = ImageTexture.create_from_image(plate_img)
			new_plate.set_meta("plate_image", plate_img)
			new_plate.set_meta("plate_texture", plate_tex)
			
	new_plate.set_meta("scrub_progress", 0.0)
	new_plate.set_meta("plate_cleaned", false)
	new_plate.set_meta("is_cracked", (randf() * 100.0) > 90.0)
	desk_plates.append(new_plate)

# --- LEVEL 2 SMALL TICKET CARD SPAWNING ---
func _on_spawn_desk_card() -> void:
	if wash_popup.visible or lucky_draw.visible:
		return
		
	if coins >= 10:
		coins -= 10
		update_ui()
		spawn_card_instance()

func spawn_card_instance() -> void:
	if not lucky_draw_card:
		return
		
	var new_card = lucky_draw_card.duplicate() as Sprite2D
	add_child(new_card)
	new_card.visible = true
	new_card.global_position = get_viewport_rect().size / 2
	new_card.scale = Vector2(0.2, 0.2)
	
	var source_tex = original_card_texture if original_card_texture else lucky_draw_card.texture
	if source_tex:
		var base_image = source_tex.get_image()
		if base_image:
			var card_img = base_image.duplicate() as Image
			card_img.convert(Image.FORMAT_RGBA8)
			var card_tex = ImageTexture.create_from_image(card_img)
			new_card.set_meta("card_image", card_img)
			new_card.set_meta("card_texture", card_tex)
			new_card.texture = card_tex
			
	desk_cards.append(new_card)

# --- MOUSE INPUTS FOR DESK & CARDS ---
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		var mouse_pos = get_global_mouse_position()
		
		if event.button_index == MOUSE_BUTTON_LEFT and not dragged_plate and not wash_popup.visible and not lucky_draw.visible:
			var clicked_card = null
			for card in desk_cards:
				if is_instance_valid(card) and card.visible:
					if card.get_rect().has_point(card.to_local(mouse_pos)):
						clicked_card = card
						break
			
			if clicked_card:
				desk_cards.erase(clicked_card)
				clicked_card.queue_free()
				open_lucky_draw_popup()
				return
				
			for plate in desk_plates:
				if is_instance_valid(plate) and plate.visible:
					if plate.get_rect().has_point(plate.to_local(mouse_pos)):
						current_washing_plate = plate
						plate.visible = false
						
						if phone and not phone_accepted: phone.visible = false
						
						wash_popup.visible = true
						scrubber_sprite.visible = true
						Input.set_mouse_mode(Input.MOUSE_MODE_HIDDEN)
						last_mouse_pos = get_global_mouse_position()
						
						scrub_progress = plate.get_meta("scrub_progress")
						plate_cleaned = plate.get_meta("plate_cleaned")
						is_cracked = plate.get_meta("is_cracked")
						is_washing = not plate_cleaned
						
						if plate.has_meta("plate_texture"):
							dirty_plate.texture = plate.get_meta("plate_texture")
							
						if plate_cleaned:
							if dirty_plate: dirty_plate.visible = false
							if is_cracked:
								if clean_plate: clean_plate.visible = false
								if cracked_sprite: cracked_sprite.visible = true
							else:
								if clean_plate: clean_plate.visible = true
								if cracked_sprite: cracked_sprite.visible = false
						else:
							if dirty_plate: dirty_plate.visible = true
							if clean_plate: clean_plate.visible = false
							if cracked_sprite: cracked_sprite.visible = false
							
						if claim_button: claim_button.visible = true
						if odds_label: odds_label.text = "90% Chance; +10 Coins\n10% Chance; -20 Coins"
						
						for p in desk_plates:
							if is_instance_valid(p) and p != current_washing_plate:
								p.visible = false
						for c in desk_cards:
							if is_instance_valid(c):
								c.visible = false
						break

		elif event.button_index == MOUSE_BUTTON_RIGHT and not wash_popup.visible and not lucky_draw.visible:
			if dragged_plate:
				dragged_plate = null
			else:
				for plate in desk_plates:
					if is_instance_valid(plate) and plate.visible:
						if plate.get_rect().has_point(plate.to_local(mouse_pos)):
							dragged_plate = plate
							break
				if not dragged_plate:
					for card in desk_cards:
						if is_instance_valid(card) and card.visible:
							if card.get_rect().has_point(card.to_local(mouse_pos)):
								dragged_plate = card
								break

func finish_cleaning() -> void:
	plate_cleaned = true
	is_washing = false
	if dirty_plate: dirty_plate.visible = false
	if is_cracked:
		if clean_plate: clean_plate.visible = false
		if cracked_sprite: cracked_sprite.visible = true
	else:
		if clean_plate: clean_plate.visible = true
		if cracked_sprite: cracked_sprite.visible = false

func _on_claim_button_pressed() -> void:
	if not plate_cleaned:
		finish_cleaning()
		
	if is_cracked:
		coins -= 20
	else:
		coins += 10
	update_ui()
	
	if current_washing_plate and is_instance_valid(current_washing_plate):
		desk_plates.erase(current_washing_plate)
		current_washing_plate.queue_free()
	current_washing_plate = null
	close_wash_popup()

func close_wash_popup() -> void:
	wash_popup.visible = false
	scrubber_sprite.visible = false
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	
	if phone and not phone_accepted and not phone_resolved: 
		phone.visible = true
	
	for p in desk_plates:
		if is_instance_valid(p):
			p.visible = true
	for c in desk_cards:
		if is_instance_valid(c):
			c.visible = true

	if bgm_player and not bgm_player.playing:
		bgm_player.play()
