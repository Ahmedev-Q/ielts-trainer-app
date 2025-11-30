# Notification.gd
extends Control

@onready var label: Label = $PanelContainer/Label
@onready var animation_player: AnimationPlayer = $AnimationPlayer

# تعرض الإشعار مع رسالة محددة ولمدة معينة
func show_message(message: String, duration: float = 2.0):
	label.text = message
	animation_player.play("fade_in_out", -1, 1.0, false)
	# يمكنك تخصيص سرعة الأنيميشن هنا إذا أردت
		
	# انتظر حتى ينتهي الأنيميشن قبل إخفاء العقدة
	await get_tree().create_timer(duration).timeout
	if is_instance_valid(self):
		queue_free()

# قم بإنشاء أنيميشن بسيط في AnimationPlayer
# اسمه "fade_in_out" يقوم بتغيير خاصية modulate.a (الشفافية)
# من 0 -> 1 (في 0.3 ثانية) ثم من 1 -> 0 (بعد 1.4 ثانية)
