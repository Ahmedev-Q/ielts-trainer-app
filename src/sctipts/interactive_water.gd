# الكود الآن مصمم ليعمل على عقدة من نوع Control
extends Control

# --- متغير لتفعيل وضع المرآة ---
@export var mirrored: bool = false

# --- إعدادات يمكنك تغييرها (القيم الافتراضية المحدثة) ---
@export_group("Surface Properties")
@export var surface_points = 50

@export_group("Physics")
@export var tension = 0.02
@export var damping = 0.05
@export var spread = 0.05

@export_group("Mouse Interaction")
@export var interaction_force = 60.0
@export var interaction_area_width = 45.0

@export_group("Base Wave")
@export var horizontal_wave_speed = 1.6
@export var horizontal_wave_freq = 4.0
@export var horizontal_wave_amp = 60.0
@export var vertical_wave_speed = 2.9
@export var vertical_wave_amp = 50.0

# --- متغيرات داخلية ---
var points = []
var velocities = []
var polygon_points = PackedVector2Array()
var time_elapsed = 0.0
var surface_length = 0.0

# --- جديد: متغير قفل مشترك ---
# سيتم تعيينه من قبل أول عقدة يتم تحميلها
static var is_globally_locked = false

@onready var polygon = $WaterPolygon
@onready var pull_area = $PullArea
@onready var push_area = $PushArea


func _ready():
	var screen_size = size
	
	surface_length = screen_size.y * 1.5
	var y_offset = (surface_length - screen_size.y) / -2.0
	
	var mirror_direction = -1.0 if mirrored else 1.0
	
	var pull_shape = pull_area.get_child(0) as CollisionShape2D
	pull_shape.shape.size = Vector2(interaction_area_width, screen_size.y)
	pull_shape.position = Vector2(interaction_area_width / 2.0, screen_size.y / 2.0)
	
	var push_shape = push_area.get_child(0) as CollisionShape2D
	push_shape.shape.size = Vector2(interaction_area_width, screen_size.y)
	push_shape.position = Vector2(pull_shape.position.x + interaction_area_width, screen_size.y / 2.0)

	points.resize(surface_points)
	velocities.resize(surface_points)
	polygon_points.resize(surface_points + 2)

	var spacing = surface_length / (surface_points - 1)
	for i in range(surface_points):
		points[i] = Vector2(0, y_offset + (i * spacing))
		velocities[i] = 0.0
	
	var poly_width = screen_size.x * 1.5
	var poly_height = screen_size.y * 1.5
	polygon_points[surface_points] = Vector2(poly_width * mirror_direction, poly_height)
	polygon_points[surface_points + 1] = Vector2(poly_width * mirror_direction, -poly_height)

	# ربط إشارات الدخول والخروج
	pull_area.mouse_entered.connect(on_any_area_entered.bind(interaction_force))
	push_area.mouse_entered.connect(on_any_area_entered.bind(interaction_force * -1.0))
	
	pull_area.mouse_exited.connect(on_any_area_exited)
	push_area.mouse_exited.connect(on_any_area_exited)


func _process(delta):
	# (الكود هنا لم يتغير)
	time_elapsed += delta
	var mirror_direction = -1.0 if mirrored else 1.0
	var horizontal_offset = cos(time_elapsed * horizontal_wave_speed) * horizontal_wave_amp
	var vertical_offset = sin(time_elapsed * vertical_wave_speed) * vertical_wave_amp
	for i in range(surface_points):
		var base_x_position = horizontal_offset * sin(points[i].y / surface_length * PI * horizontal_wave_freq) * mirror_direction
		var force = tension * (base_x_position - points[i].x) - velocities[i] * damping
		velocities[i] += force
		points[i].x += velocities[i]
	var left_deltas = []; left_deltas.resize(surface_points)
	var right_deltas = []; right_deltas.resize(surface_points)
	for _j in range(8):
		for i in range(surface_points):
			if i > 0: left_deltas[i] = spread * (points[i].x - points[i-1].x); velocities[i-1] += left_deltas[i]
			if i < surface_points - 1: right_deltas[i] = spread * (points[i].x - points[i+1].x); velocities[i+1] += right_deltas[i]
		for i in range(surface_points):
			if i > 0: points[i-1].x += left_deltas[i]
			if i < surface_points - 1: points[i+1].x += right_deltas[i]
	var base_position = Vector2(0, vertical_offset)
	for i in range(surface_points): polygon_points[i] = points[i] + base_position
	var screen_size = size; var poly_width = screen_size.x * 1.5; var poly_height = screen_size.y * 1.5
	polygon_points[surface_points] = Vector2(poly_width * mirror_direction, poly_height) + base_position
	polygon_points[surface_points + 1] = Vector2(poly_width * mirror_direction, -poly_height) + base_position
	polygon.polygon = polygon_points


# --- دوال التفاعل الجديدة التي تستخدم القفل المشترك ---

func on_any_area_entered(force_to_apply):
	# تحقق من القفل المشترك أولاً
	if not is_globally_locked:
		is_globally_locked = true # قفل النظام للجميع
		apply_force_at_mouse(force_to_apply)

func on_any_area_exited():
	# ننتظر إطارًا واحدًا قبل التحقق
	await get_tree().process_frame
	
	# نتحقق من كل العقد في المجموعة
	var nodes_in_group = get_tree().get_nodes_in_group("interactive_surfaces")
	for node in nodes_in_group:
		# إذا كان الماوس لا يزال فوق أي منطقة في أي من العقد، لا تفعل شيئًا
		if node.is_mouse_over_any_area():
			return
			
	# إذا خرج الماوس من كل المناطق في كل العقد، فك القفل
	is_globally_locked = false

# دالة مساعدة للتحقق مما إذا كان الماوس فوق أي من مناطق هذه العقدة
func is_mouse_over_any_area() -> bool:
	# has_overlapping_bodies() لا تعمل مع الماوس، لذا نستخدم طريقة أخرى
	var mouse_pos = get_global_mouse_position()
	return pull_area.get_global_rect().has_point(mouse_pos) or \
		   push_area.get_global_rect().has_point(mouse_pos)

func apply_force_at_mouse(force_value):
	var mirror_direction = -1.0 if mirrored else 1.0
	var mouse_pos = get_local_mouse_position()
	var closest_point_index = -1
	var min_dist = INF
	for i in range(surface_points):
		var dist = abs(points[i].y - mouse_pos.y)
		if dist < min_dist:
			min_dist = dist
			closest_point_index = i
	if closest_point_index != -1:
		velocities[closest_point_index] = force_value * mirror_direction
