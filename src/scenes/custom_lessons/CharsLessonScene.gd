# CharsLessonScene.gd
extends Control

# مراجع للمشاهد والعقد
const CharButtonScene = preload("res://scenes/components/CharacterButton.tscn")
@onready var rows_container = $VB/RowsContainer
@onready var start_button = $VB/RowsContainer/Row3/Shift/HB/StartButton
@onready var back_button = $VB/RowsContainer/Row3/Shift/HB/BackButton
@onready var shift_button = $VB/RowsContainer/Row3/Shift

@onready var word_count_slider: Slider = $VB/RowsContainer/Row3/Shift/HBox/WordCountSlider
@onready var word_count_label: Label = $VB/RowsContainer/Row3/Shift/HBox/WordCountLabel
@onready var selected_chars_label: Label = $SelectedCharsLabel

var selected_chars = {} # مثال: {"q": true, "Q": true, "!": true}
var is_shift_active = false
var key_to_button_map = {}

func _ready():
	# ربط الإشارات لجميع أزرار الأحرف
	for row in rows_container.get_children():
		if row is HBoxContainer:
			for button in row.get_children():
				# استخدام "is" للتحقق من نوع الزر مباشرة. هذه الطريقة أكثر موثوقية.
				if button is CharacterButton:
					# تأكد من أن السكربت CharacterButton.gd لديه class_name CharacterButton في الأعلى
					button.char_toggled.connect(_on_char_toggled)
					print("Connecting button: ", button.character) # للتشخيص، يمكنك حذفها لاحقًا
	# ربط الأزرار الرئيسية
	start_button.pressed.connect(_on_start_button_pressed)
	start_button.disabled = true
	back_button.pressed.connect(_on_back_button_pressed)
	shift_button.pressed.connect(_on_shift_toggled)
	shift_button.toggle_mode = true
	
	# 2. ربط إشارة السلايدر وتعيين القيمة الأولية للـ Label
	word_count_slider.value_changed.connect(_on_word_count_slider_changed)
	# استدعاء الدالة يدويًا مرة واحدة لضبط النص عند بدء المشهد
	_on_word_count_slider_changed(word_count_slider.value)
	print("--- Scene Ready ---") # للتشخيص
	# بناء خريطة المفاتيح والأزرار لسهولة الوصول
	build_key_map()
	_update_selected_chars_label()
	_apply_temporary_fixes()
	
func _on_char_toggled(char_being_toggled: String, is_selected: bool):
	print("Toggled: ", char_being_toggled, " | Selected: ", is_selected)
	
	if is_selected:
		selected_chars[char_being_toggled] = true
	else:
		if selected_chars.has(char_being_toggled):
			selected_chars.erase(char_being_toggled)
	start_button.disabled = selected_chars.is_empty()
	_update_selected_chars_label()

func add_special_characters(text: String, all_selected_chars: Array) -> String:
	# 1. تحويل كل النص إلى أحرف صغيرة كأساس
	var processed_text = text.to_lower()
	# 2. --- المنطق الجديد والمُصحَّح للتحويل الذكي ---
	var new_text = ""
	# --- متغير التبديل العام، يتم تعريفه مرة واحدة خارج الحلقة ---
	var capitalize_next = true 
	
	for char_in_text in processed_text:
		var lower_char = char_in_text.to_lower()
		var upper_char = char_in_text.to_upper()
		# هل الحرف الكبير لهذا الحرف موجود ضمن اختيارات المستخدم؟
		var is_capital_selected = all_selected_chars.has(upper_char)
		# هل الحرف الصغير لهذا الحرف موجود ضمن اختيارات المستخدم؟
		var is_lower_selected = all_selected_chars.has(lower_char)
		
		if is_capital_selected and is_lower_selected:
			# الحالة 1: تم اختيار الحالتين (e و E) -> نطبق منطق التبديل
			if capitalize_next:
				new_text += upper_char
			else:
				new_text += lower_char
			# --- نغير حالة التبديل فقط عندما نجد حرفًا يفي بهذا الشرط ---
			capitalize_next = not capitalize_next
		elif is_capital_selected:
			# الحالة 2: تم اختيار الحالة الكبيرة فقط (L) -> طبقها دائمًا
			new_text += upper_char
		else:
			# الحالة 3: تم اختيار الصغيرة فقط أو لم يتم اختيار أي منهما -> اتركها صغيرة
			new_text += lower_char
	processed_text = new_text
	
	# 3. إضافة الرموز والأرقام (الكود كما هو، لا تغيير هنا)
	var words: Array = processed_text.split(" ")
	for character in all_selected_chars:
		if not character.is_valid_identifier():
			var repeat_count = randi_range(2, 6)
			for i in range(repeat_count):
				if words.is_empty(): break
				var random_index = randi() % words.size()
				if character.is_valid_int():
					words.insert(random_index, character)
				else:
					words[random_index] += character
	words.shuffle()
	return " ".join(words)

# دالة جديدة لبناء الخريطة
func build_key_map():
	# مسح الخريطة القديمة لضمان عدم وجود قيم مكررة
	key_to_button_map.clear()
	for row in rows_container.get_children():
		if row is HBoxContainer:
			for button in row.get_children():
				if button is CharacterButton:
					# 1. ربط الحرف/الرمز الأساسي (بدون Shift)
					if not button.character.is_empty():
						key_to_button_map[button.character] = button
					# 2. ربط الحرف/الرمز مع Shift
					if not button.shift_character.is_empty():
						key_to_button_map[button.shift_character] = button
					# 3. (احتياطي) ربط النسخة الصغيرة من الحرف الأساسي
					# هذا يضمن أن أحرف مثل 'q' تعمل حتى لو كان الحرف الأساسي 'Q'
					var lower_char = button.character.to_lower()
					if not lower_char.is_empty() and not key_to_button_map.has(lower_char):
						key_to_button_map[lower_char] = button
	# (اختياري) طباعة الخريطة النهائية للتشخيص والتأكد من أنها تحتوي على كل شيء
	print("--- Key-to-Button Map Built ---")
	print(key_to_button_map)

func _on_word_count_slider_changed(value: float):
	word_count_label.text = str(int(value))
	
func _on_start_button_pressed():
	if selected_chars.is_empty(): return
	
	var word_count = int(word_count_slider.value)
	var all_selected_chars = selected_chars.keys()
	# فصل الأحرف العادية عن الرموز لتصفية الكلمات
	var normal_chars_for_filtering = []
	for character in all_selected_chars:
		# الطريقة الصحيحة للتحقق من الحرف الصغير
		if character.to_upper() != character and character.is_valid_identifier():
			normal_chars_for_filtering.append(character)
	# أضف الأحرف الصغيرة المقابلة لأي أحرف كبيرة تم اختيارها
	for character in all_selected_chars:
		if character.to_lower() != character and character.is_valid_identifier():
			var lower_char = character.to_lower()
			if not normal_chars_for_filtering.has(lower_char):
				normal_chars_for_filtering.append(lower_char)
	# 3. تصفية الكلمات وتوليد النص الأساسي (الكود كما هو)
	var filtered_words = DataManager.get_words_from_allowed_chars(normal_chars_for_filtering)
	var final_text = ""
	if not filtered_words.is_empty():
		final_text = GrammarRules.generate_sentence_from_words(filtered_words, word_count, word_count + 5)
	if final_text.is_empty() or final_text.begins_with("Could not"):
		# ... الخطة البديلة (الكود كما هو)
		var words_array = []
		var all_available_words = []
		for category in filtered_words: all_available_words.append_array(filtered_words[category])
		if not all_available_words.is_empty():
			for i in range(word_count): words_array.append(all_available_words.pick_random())
			final_text = " ".join(words_array)
		else:
			for i in range(word_count):
				var word = ""
				var word_len = randi_range(3, 7)
				if not normal_chars_for_filtering.is_empty():
					for j in range(word_len): word += normal_chars_for_filtering.pick_random()
				words_array.append(word)
			final_text = " ".join(words_array)
	# 4. استدعاء النسخة النهائية من دالة إضافة الأحرف الخاصة
	final_text = add_special_characters(final_text, all_selected_chars)
	# 5. بدء الدرس
	CurrentSession.start_custom_lesson(final_text.strip_edges())
	get_tree().change_scene_to_file("res://scenes/LessonScene.tscn")

func _on_shift_toggled():
	is_shift_active = shift_button.button_pressed
	for row in rows_container.get_children():
		if row is HBoxContainer:
			for button in row.get_children():
				if button is CharacterButton:
					# نمرر الحالة الجديدة للزر
					button.set_shift_mode(is_shift_active, selected_chars)

# دالة لمعالجة ضغطات المفاتيح
func _input(event: InputEvent):
	if get_viewport().is_input_handled():
		return
	# --- نركز فقط على الأحداث التي تم ضغطها ولها تمثيل نصي ---
	if not (event is InputEventKey and event.is_pressed() and not event.is_echo()):
		return
	# --- التعامل الخاص بزر Shift (لتبديل وضع الأزرار) ---
	if event.keycode == KEY_SHIFT:
		shift_button.button_pressed = not shift_button.button_pressed
		_on_shift_toggled()
		get_viewport().set_input_as_handled()
		return
	# --- الطريقة الجديدة والأكثر موثوقية للحصول على الحرف/الرمز ---
	# event.as_text() يعطينا الحرف النهائي الذي سيتم طباعته (مثل "Q" أو "!")
	var key_char = event.as_text()
	
	# إذا كان الحرف فارغاً (مثل الضغط على Ctrl)، نتجاهله
	if key_char.is_empty():
		return
	# --- البحث عن الزر المقابل في الخريطة ---
	# نستخدم key_char مباشرة لأنه يحتوي على الحالة الصحيحة (كبيرة أو صغيرة أو رمز)
	if key_to_button_map.has(key_char):
		var button_to_press = key_to_button_map[key_char]
		# استدعاء دالة المحاكاة
		button_to_press.simulate_press()
		# إخبار Godot بأننا تعاملنا مع هذا الإدخال
		get_viewport().set_input_as_handled()

func _update_selected_chars_label():
	if selected_chars.is_empty():
		selected_chars_label.text = ""
		return
	# جلب كل المفاتيح (الأحرف المختارة) من القاموس
	var chars_list = selected_chars.keys()
	chars_list.sort() # ترتيبها أبجديًا
	selected_chars_label.text = "Selected:\n" + "\n".join(chars_list)

func _on_back_button_pressed():
	get_tree().change_scene_to_file("res://scenes/MainMenu.tscn")
	
# =============================================================================
# !! ملاحظة للمطور: هذه دالة مؤقتة !!
# يجب حذف هذه الدالة بالكامل بعد إصلاح مشكلة ربط أزرار الرموز بالكيبورد.
# =============================================================================
func _apply_temporary_fixes():
	# قائمة بالرموز التي بها مشاكل (يمكنك تعديلها)
	var problematic_chars = [";", "'", "[", "]", ",", ".", "/", ":", "-", "="]
	# رسالة التلميح التي ستظهر
	var tooltip_message = "This key does not currently work with keyboard input."
	# المرور على كل الأزرار في الواجهة
	for row in rows_container.get_children():
		if row is HBoxContainer:
			for button in row.get_children():
				if button is CharacterButton:
					# التحقق مما إذا كان الزر واحداً من الأزرار التي بها مشاكل
					if problematic_chars.has(button.character):
						# 1. تغيير لونه إلى البرتقالي بشكل دائم
						button.modulate = Color.ORANGE
						# 2. إضافة رسالة التلميح
						button.tooltip_text = tooltip_message
						print("Applied temporary fix to button: ", button.character)
