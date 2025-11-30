# PlayerProgress.gd (النسخة المحصّنة باستخدام مفاتيح نصية)
extends Node

const SAVE_PATH = "user://player_progress.dat"

# --- التغيير الرئيسي الأول: المفاتيح الآن نصية ---
var data = {
	"unlocked_levels": {
		"1": true # المستوى "1" مفتوح دائمًا
	},
	# --- إضافة جديدة: قاموس لتخزين المراحل المنجزة ---
	"completed_nodes": {} # الهيكل: {"1-1": true, "1-2": true, ...}
}

func _ready():
	load_progress()

# --- الدوال العامة (API) ---

func unlock_level(level_number: int):
	# --- التغيير: تحويل الرقم إلى نص عند استخدامه كمفتاح ---
	var level_key = str(level_number)
	if not data.unlocked_levels.has(level_key) or not data.unlocked_levels[level_key]:
		data.unlocked_levels[level_key] = true
		print("PlayerProgress: Level '", level_key, "' unlocked!")
		save_progress()

func is_level_unlocked(level_number: int) -> bool:
	# --- التغيير: تحويل الرقم إلى نص عند استخدامه كمفتاح ---
	var level_key = str(level_number)
	return data.unlocked_levels.get(level_key, false)

# دالة لتسجيل أن اللاعب أكمل مرحلة معينة
func complete_node(node_id: String):
	if not data.completed_nodes.has(node_id):
		data.completed_nodes[node_id] = true
		print("PlayerProgress: Node '", node_id, "' marked as completed.")
		save_progress() #  احفظ التقدم بعد كل إنجاز

# دالة للتحقق مما إذا كانت مرحلة معينة قد أُنجزت
func is_node_completed(node_id: String) -> bool:
	return data.completed_nodes.get(node_id, false)
	
#دوال الحفظ والتحميل 
func save_progress():
	var file = FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if FileAccess.get_open_error() == OK and file:
		var json_string = JSON.stringify(data, "  ")
		file.store_string(json_string)
		print("PlayerProgress: Progress saved successfully to", SAVE_PATH)
		print("Data saved: ", json_string) # <<<< أضفنا هذا السطر للتحقق
	else:
		printerr("PlayerProgress: An error occurred while trying to save the file.")

func load_progress():
	if not FileAccess.file_exists(SAVE_PATH):
		print("PlayerProgress: No save file found. Using default progress.")
		return

	var file = FileAccess.open(SAVE_PATH, FileAccess.READ)
	if FileAccess.get_open_error() == OK and file:
		var json_string = file.get_as_text()
		# --- التحقق من أن الملف ليس فارغًا ---
		if json_string.is_empty():
			printerr("PlayerProgress: Save file is empty.")
			return
			
		var parse_result = JSON.parse_string(json_string)
		
		if parse_result != null:
			# استخدام نفس منطق الدمج الآمن
			var loaded_data = parse_result
			for key in loaded_data:
				data[key] = loaded_data[key]
			print("PlayerProgress: Progress loaded successfully.")
			print("Data loaded: ", data) # <<<< أضفنا هذا السطر للتحقق
		else:
			printerr("PlayerProgress: Error parsing save file. Content: ", json_string)
	else:
		printerr("PlayerProgress: An error occurred while trying to open the save file.")
