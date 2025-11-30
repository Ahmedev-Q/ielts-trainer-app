# OptionButton.gd
extends Button

var is_correct_answer := false

func setup(data: Dictionary):
	self.text = data.get("text", "N/A")
	self.is_correct_answer = data.get("is_correct", false)

# دالة لتغيير اللون (سنستخدم StyleBox)
func set_color(color_name: String):
	match color_name:
		"green":
			# سنقوم بإنشاء هذه الـ StyleBoxes في المحرر لاحقاً
			add_theme_stylebox_override("normal", preload("res://assets/themes/quiz/green_stylebox.tres"))
		"orange":
			add_theme_stylebox_override("normal", preload("res://assets/themes/quiz/orange_stylebox.tres"))
		"green_outline":
			add_theme_stylebox_override("normal", preload("res://assets/themes/quiz/green_outline_stylebox.tres"))
