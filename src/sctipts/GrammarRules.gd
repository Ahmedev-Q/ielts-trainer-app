# GrammarRules.gd
extends Node
# سكربت متقدم لتوليد جمل عشوائية ذات معنى منطقي باستخدام "سلاسل الحالات" والتصنيف الدلالي.
# يعتمد على Autoload اسمه DataManager لجلب الكلمات.
#
# الوظيفة الرئيسية:
# GrammarRules.generate_sentence(min_words, max_words) -> String
# GrammarRules.generate_multiple_sentences(total_words, min_len, max_len) -> String

# --- القواعد الأساسية لبناء الجملة (التصنيف الدلالي) ---

# قاموس لتخزين قواعد الانتقال بين أنواع الكلمات (سلاسل الحالات).
# المفتاح: نوع الكلمة الحالية.
# القيمة: مصفوفة بأنواع الكلمات التالية الممكنة.
static var transition_rules = {
	# فئات جديدة: الضمائر وأفعال الكينونة (Be)
	"PRONOUNS": ["V_ACTION_HUMAN_PRES", "V_STATE_PRES", "BE_VERBS_PRES", "BE_VERBS_PAST", "PREPOSITIONS"],
	"BE_VERBS_PRES": ["ADVERBS", "ADJ_PHYSICAL", "ADJ_EMOTIONAL", "ADJ_QUALITY", "PREPOSITIONS", "ARTICLES"], # يمكن أن يتبعها أداة تعريف (I am a student)
	"BE_VERBS_PAST": ["ADVERBS", "ADJ_PHYSICAL", "ADJ_EMOTIONAL", "ADJ_QUALITY", "PREPOSITIONS", "ARTICLES"], # يمكن أن يتبعها أداة تعريف (I was a student)
	
	# 1. البداية - يجب أن تبدأ الجملة بفاعل أو أداة تعريف تسبقه.
	"start":        ["ARTICLES", "N_HUMAN_S", "N_HUMAN_P", "PRONOUNS"],

	# 2. الأدوات (A/AN/THE) - يمكن أن تتبعها صفة أو اسم (مفرد فقط لأن الأدوات هي A/AN/THE).
	"ARTICLES":     ["ADJ_PHYSICAL", "ADJ_EMOTIONAL", "ADJ_QUALITY", "ADJ_COLOR",
					 "N_HUMAN_S", "N_ANIMAL_S", "N_PLANT_S", "N_OBJECT_FIXED_S", "N_OBJECT_FIXED_P", "N_OBJECT_MOVE_S", "N_OBJECT_MOVE_P", "N_PLACE_S", "N_CONCEPT_ABSTRACT_S"],

	# 3. الصفات - يجب أن تتبع باسم.
	"ADJ_PHYSICAL":   ["N_HUMAN_S", "N_HUMAN_P", "N_ANIMAL_S", "N_ANIMAL_P", "N_PLANT_S", "N_PLANT_P", "N_OBJECT_FIXED_S", "N_OBJECT_FIXED_P", "N_OBJECT_MOVE_S", "N_OBJECT_MOVE_P", "N_PLACE_S", "N_PLACE_P"],
	"ADJ_EMOTIONAL":  ["N_HUMAN_S", "N_HUMAN_P", "N_ANIMAL_S", "N_ANIMAL_P"],
	"ADJ_QUALITY":    ["N_CONCEPT_ABSTRACT_S", "N_CONCEPT_ABSTRACT_P", "N_OBJECT_FIXED_S", "N_OBJECT_FIXED_P", "N_OBJECT_MOVE_S", "N_OBJECT_MOVE_P"],
	"ADJ_COLOR":      ["N_OBJECT_FIXED_S", "N_OBJECT_FIXED_P", "N_OBJECT_MOVE_S", "N_OBJECT_MOVE_P", "N_PLANT_S", "N_PLANT_P"],

	# 4. الأسماء (الفاعل) - مفرد - يجب أن يتبعها فعل (مضارع أو ماضي) أو فعل حالة أو حرف جر.
	"N_HUMAN_S":    ["V_ACTION_HUMAN_PRES", "V_STATE_PRES", "BE_VERBS_PRES", "BE_VERBS_PAST", "PREPOSITIONS"],
	"N_ANIMAL_S":   ["V_ACTION_ANIMAL_PRES", "V_STATE_PRES", "BE_VERBS_PRES", "BE_VERBS_PAST", "PREPOSITIONS"],
	"N_PLANT_S":    ["V_ACTION_NATURAL_PRES", "V_STATE_PRES", "BE_VERBS_PRES", "BE_VERBS_PAST", "PREPOSITIONS"],
	"N_OBJECT_MOVE_S": ["V_STATE_PRES", "V_ACTION_NATURAL_PRES", "BE_VERBS_PRES", "BE_VERBS_PAST", "PREPOSITIONS"],
	"N_OBJECT_FIXED_S": ["V_STATE_PRES", "V_ACTION_NATURAL_PRES", "BE_VERBS_PRES", "BE_VERBS_PAST", "PREPOSITIONS"],
	"N_PLACE_S":    ["V_STATE_PRES", "BE_VERBS_PRES", "BE_VERBS_PAST", "PREPOSITIONS"], 
	"N_CONCEPT_ABSTRACT_S": ["V_STATE_PRES", "BE_VERBS_PRES", "BE_VERBS_PAST", "PREPOSITIONS"], 
	"N_CONCEPT_TIME_S": ["PREPOSITIONS"], 

	# 5. الأسماء (الفاعل) - جمع - يجب أن يتبعها فعل (مضارع أو ماضي) أو فعل حالة أو حرف جر.
	"N_HUMAN_P":    ["V_ACTION_HUMAN_PRES", "V_STATE_PRES", "BE_VERBS_PRES", "BE_VERBS_PAST", "PREPOSITIONS"],
	"N_ANIMAL_P":   ["V_ACTION_ANIMAL_PRES", "V_STATE_PRES", "BE_VERBS_PRES", "BE_VERBS_PAST", "PREPOSITIONS"],
	"N_PLANT_P":    ["V_ACTION_NATURAL_PRES", "V_STATE_PRES", "BE_VERBS_PRES", "BE_VERBS_PAST", "PREPOSITIONS"],
	"N_OBJECT_MOVE_P": ["V_STATE_PRES", "V_ACTION_NATURAL_PRES", "BE_VERBS_PRES", "BE_VERBS_PAST", "PREPOSITIONS"],
	"N_OBJECT_FIXED_P": ["V_STATE_PRES", "V_ACTION_NATURAL_PRES", "BE_VERBS_PRES", "BE_VERBS_PAST", "PREPOSITIONS"],
	"N_PLACE_P":    ["V_STATE_PRES", "BE_VERBS_PRES", "BE_VERBS_PAST", "PREPOSITIONS"],
	"N_CONCEPT_ABSTRACT_P": ["V_STATE_PRES", "BE_VERBS_PRES", "BE_VERBS_PAST", "PREPOSITIONS"],
	"N_CONCEPT_TIME_P": ["PREPOSITIONS"],

	# 6. الأفعال (المضارع) - الأفعال المتعدية تحتاج مفعول به أو ظرف.
	"V_ACTION_HUMAN_PRES": ["ADVERBS", "ARTICLES", "N_OBJECT_FIXED_S", "N_OBJECT_FIXED_P", "N_CONCEPT_ABSTRACT_S", "N_CONCEPT_ABSTRACT_P", "PREPOSITIONS", "PRONOUNS"],
	"V_ACTION_ANIMAL_PRES": ["ADVERBS", "PREPOSITIONS"], 
	"V_ACTION_NATURAL_PRES": ["ADVERBS", "PREPOSITIONS"], 
	"V_STATE_PRES": ["ADVERBS", "ADJ_PHYSICAL", "ADJ_EMOTIONAL", "ADJ_QUALITY", "PREPOSITIONS"], 

	# 7. الظروف والحروف والأدوات الأخرى
	"ADVERBS":      ["V_ACTION_HUMAN_PRES", "V_STATE_PRES", "V_ACTION_ANIMAL_PRES", "PREPOSITIONS", "CONJUNCTIONS", "BE_VERBS_PRES", "BE_VERBS_PAST"],
	"PREPOSITIONS": ["ARTICLES", "N_HUMAN_S", "N_PLACE_S", "N_CONCEPT_TIME_S", "N_CONCEPT_ABSTRACT_S", "N_ANIMAL_S", "N_OBJECT_FIXED_S", "PRONOUNS"],
	"CONJUNCTIONS": ["ARTICLES", "N_HUMAN_S", "N_HUMAN_P", "ADJ_PHYSICAL", "ADVERBS", "V_ACTION_HUMAN_PRES", "PRONOUNS"],
	"INTERJECTIONS":[] # تم إزالة فئة التعجب من جميع القواعد
}

# --- الدوال المساعدة لتحديد نوع الكلمة (مفرد/جمع، ماضي/مضارع) ---

## تحويل حالة الفعل إلى فئة الفعل الأساسية (للسهولة).
static func _get_base_verb_category(state: String) -> String:
	# مثال: V_ACTION_HUMAN_PRES -> V_ACTION_HUMAN
	if state.begins_with("V_"):
		return state.substr(0, state.length() - 5)
	return ""

# --- الدالة العامة لتوليد الجملة ---

## تولد جملة واحدة ذات معنى منطقي بناءً على قواعد الانتقال.
## @param word_count_min: الحد الأدنى لعدد كلمات الجملة.
## @param word_count_max: الحد الأقصى لعدد كلمات الجملة.
## @return: جملة مولدة بصيغة String.
static func generate_sentence(word_count_min: int = 3, word_count_max: int = 9) -> String:
	var attempts_counter = 0
	const MAX_SENTENCE_ATTEMPTS = 5 # الحد الأقصى لإعادة محاولة توليد الجملة
	
	while attempts_counter < MAX_SENTENCE_ATTEMPTS:
		attempts_counter += 1
		
		# 1. تحديد طول الجملة بشكل عشوائي ضمن النطاق المحدد.
		var sentence_words: Array[String] = []
		
		# 2. بدء السلسلة من حالة "start".
		var current_state = "start"
		var last_word = ""
		
		# 3. بناء الجملة كلمة بكلمة.
		while true: # حلقة مستمرة حتى يتم الإنهاء بالقواعد أو الوصول للحد الأقصى
			# a. اختيار نوع الكلمة التالية عشوائيًا من القواعد.
			var possible_next_states = transition_rules.get(current_state, [])
			
			# *** التحسين الأساسي: التحكم في إنهاء الجملة بالقواعد وليس بالعدد ***
			var can_end_sentence = false
			
			# إذا وصلنا للحد الأدنى من الكلمات، نبدأ بالبحث عن حالات إنهاء صالحة
			if sentence_words.size() >= word_count_min:
				# حالات الإنهاء الصالحة (التي تليها نقطة) هي عادة: الأسماء، الأفعال (غير المتعدية)، الظروف، حروف الجر (إذا كانت آخر كلمة في الجملة)
				if current_state.begins_with("N_") or current_state.begins_with("V_") or current_state == "ADVERBS" or current_state == "PREPOSITIONS" or current_state == "BE_VERBS_PRES" or current_state == "BE_VERBS_PAST":
					can_end_sentence = true
				
				# إذا كان يمكن إنهاء الجملة، نزيد احتمالية الإنهاء
				if can_end_sentence and randf() < 0.4: # 40% فرصة لإنهاء الجملة
					break
			
			# إذا تجاوزنا الحد الأقصى، يجب أن ننهي الجملة في أقرب فرصة صالحة
			if sentence_words.size() >= word_count_max:
				if can_end_sentence:
					break
				# إذا لم يكن إنهاء صالحًا، نحاول تقييد الخيارات لإنهاء صالح
				var end_states = ["ADVERBS", "PREPOSITIONS", "N_HUMAN_S", "N_HUMAN_P", "V_ACTION_HUMAN_PRES", "V_STATE_PRES", "BE_VERBS_PRES", "BE_VERBS_PAST"]
				var valid_next_end_states = []
				for state in possible_next_states:
					if end_states.has(state) or state.begins_with("N_") or state.begins_with("V_") or state.begins_with("BE_"):
						valid_next_end_states.append(state)
				
				if valid_next_end_states.is_empty():
					break # فشل في إيجاد نهاية صالحة، ننهي الجملة على أي حال
				
				possible_next_states = valid_next_end_states


			# *** التحكم في أدوات الربط وحروف الجر لتجنب التكرار ***
			if current_state == "CONJUNCTIONS":
				possible_next_states.erase("CONJUNCTIONS")
					
			if current_state == "PREPOSITIONS":
				possible_next_states.erase("PREPOSITIONS")


			if possible_next_states.is_empty():
				break 
				
			var next_state = possible_next_states.pick_random()

			# ب. تحديد فئة الكلمة الفعلية المطلوبة من DataManager.
			var category_to_get = next_state
			
			# إذا كانت فئة فعل، نختار عشوائياً ماضي أو مضارع.
			if next_state.begins_with("V_") and not next_state.begins_with("BE_"):
				var verb_base = _get_base_verb_category(next_state)
				# نختار عشوائياً بين المضارع (PRES) والماضي (PAST)
				category_to_get = verb_base + "_" + ["PRES", "PAST"].pick_random()
			
			# ج. جلب كلمة عشوائية من هذا النوع.
			var new_word = ""
			var attempts = 0
			# محاولة جلب كلمة غير مكررة.
			while attempts < 5:
				# التعديل هنا: استخدام DataManager.get_random_word(category_to_get)
				new_word = DataManager.get_random_word(category_to_get) 
				if new_word != last_word:
					break
				attempts += 1
			
			if new_word.is_empty():
				printerr("GrammarRules: Could not retrieve a word for category '%s'." % category_to_get)
				break 

			# د. تطبيق القواعد الخاصة (a/an).
			if current_state == "ARTICLES" and not sentence_words.is_empty() and sentence_words.back() == "a":
				if _starts_with_vowel(new_word):
					sentence_words[sentence_words.size() - 1] = "an"
			
			# هـ. إضافة الكلمة إلى مصفوفة الجملة.
			sentence_words.append(new_word)
			
			# و. تحديث الحالة الحالية وآخر كلمة.
			current_state = next_state # نستخدم next_state (PRES/S/P) للحسابات التالية
			last_word = new_word

		# 4. تجميع الكلمات وتنسيق الجملة النهائية.
		if sentence_words.size() >= word_count_min:
			# تم توليد جملة ناجحة
			var final_sentence = " ".join(sentence_words)
			
			# الحرف الأول كبير والنهاية بنقطة.
			final_sentence = final_sentence.capitalize() + "."
			
			return final_sentence

	# إذا فشلت كل المحاولات
	return "Error: Could not generate a sentence."

## تولد سلسلة من الجمل بدلاً من جملة واحدة عملاقة.
## @param total_words: العدد الإجمالي للكلمات المطلوبة.
## @param min_len: الحد الأدنى لطول الجملة الواحدة.
## @param max_len: الحد الأقصى لطول الجملة الواحدة.
## @return: سلسلة من الجمل المولدة بصيغة String.
static func generate_multiple_sentences(total_words: int, min_len: int = 5, max_len: int = 10) -> String:
	var generated_text = []
	var current_word_count = 0
	
	while current_word_count < total_words:
		# تحديد طول الجملة التالية (يجب ألا يتجاوز العدد المتبقي من الكلمات)
		var remaining_words = total_words - current_word_count
		var current_max_len = min(max_len, remaining_words)
		
		if current_max_len < min_len:
			# إذا كان المتبقي أقل من الحد الأدنى، نتوقف
			break
			
		var sentence = generate_sentence(min_len, current_max_len)
		
		if sentence.begins_with("Error"):
			# إذا فشل التوليد، نتوقف لتجنب حلقة لا نهائية
			break
		
		generated_text.append(sentence)
		
		# حساب عدد الكلمات في الجملة المولدة
		var words_in_sentence = sentence.split(" ").size()
		current_word_count += words_in_sentence
		
	return " ".join(generated_text)

## تولد جملة بناءً على قاموس كلمات مخصص (مُصفى).
func generate_sentence_from_words(custom_word_list: Dictionary, word_count_min: int = 3, word_count_max: int = 9) -> String:
	var attempts_counter = 0
	const MAX_SENTENCE_ATTEMPTS = 10 # زدنا عدد المحاولات لأن الكلمات المتاحة أقل

	while attempts_counter < MAX_SENTENCE_ATTEMPTS:
		attempts_counter += 1
		
		var sentence_length = randi_range(word_count_min, word_count_max)
		var sentence_words: Array[String] = []
		var current_state = "start"
		var last_word = ""
		
		while sentence_words.size() < sentence_length:
			# 1. جلب الحالات التالية الممكنة
			var possible_next_states = transition_rules.get(current_state, [])
			if possible_next_states.is_empty():
				break

			# 2. تصفية الحالات التالية لتقتصر فقط على الأنواع الموجودة في القائمة المخصصة
			var available_next_states = []
			for state in possible_next_states:
				if custom_word_list.has(state) and not custom_word_list[state].is_empty():
					available_next_states.append(state)

			if available_next_states.is_empty():
				# لا توجد كلمات متاحة لمتابعة الجملة، ننهي هنا
				break
			
			var next_state = available_next_states.pick_random()
			
			# 3. جلب كلمة عشوائية من القائمة المخصصة
			var new_word = _get_random_word_from_list(custom_word_list, next_state, last_word)
			
			if new_word.is_empty():
				# فشل في العثور على كلمة مناسبة، ننهي المحاولة الحالية
				break

			# 4. تطبيق قواعد خاصة (a/an)
			if current_state == "ARTICLES" and not sentence_words.is_empty() and sentence_words.back() == "a":
				if _starts_with_vowel(new_word):
					sentence_words[sentence_words.size() - 1] = "an"
			
			sentence_words.append(new_word)
			current_state = next_state
			last_word = new_word

		# 5. تجميع الجملة إذا كانت صالحة
		if sentence_words.size() >= word_count_min:
			var final_sentence = " ".join(sentence_words).capitalize() + "."
			return final_sentence

	# إذا فشلت كل المحاولات، نرجع رسالة خطأ واضحة أو جملة بسيطة
	return "Could not form a complex sentence with the selected letters."



# --- الدوال المساعدة ---

static func _get_random_word_from_list(word_list: Dictionary, category: String, previous_word: String) -> String:
	if not word_list.has(category) or word_list[category].is_empty():
		return ""
	
	var attempts = 0
	while attempts < 5:
		var word = word_list[category].pick_random()
		if word != previous_word:
			return word
		attempts += 1
	
	# إذا فشلت المحاولات، أرجع أي كلمة متاحة
	return word_list[category].pick_random()


# لدوال المساعدة الأخرى 
static func _starts_with_vowel(word: String) -> bool:
	# قائمة حروف العلة للتحقق من قاعدة "a/an" (لا تزال ضرورية للغة الإنجليزية).
	const VOWELS = ["a", "e", "i", "o", "u"]
	if word.is_empty():
		return false
	return VOWELS.has(word[0].to_lower())
