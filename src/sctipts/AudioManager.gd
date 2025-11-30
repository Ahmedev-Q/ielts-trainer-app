# AudioManager.gd
extends Node

var music_player: AudioStreamPlayer
var current_music_stream: AudioStream
var is_playing: bool = false

# مستويات الصوت التي سنستخدمها
const VOLUME_MAP_DB = 0.0      # الصوت الأصلي للخريطة (0 ديسيبل)
const VOLUME_LESSONS_DB = -8.0 # الصوت المنخفض لأقسام الدروس (-8 ديسيبل)
# متغير جديد لتتبع الـ Tween الحالي
var active_volume_tween: Tween

func _ready():
	music_player = AudioStreamPlayer.new()
	add_child(music_player)
	music_player.bus = "Music" # مهم: إرسال الصوت إلى مسار "Music"

# دالة لتشغيل موسيقى جديدة أو استئنافها
func play_music(stream: AudioStream):
	# لا تعيد تشغيل نفس الموسيقى إذا كانت تعمل بالفعل
	if stream == current_music_stream and is_playing:
		return
	current_music_stream = stream
	music_player.stream = stream
	music_player.volume_db = VOLUME_MAP_DB # ابدأ دائماً بصوت الخريطة
	music_player.play()
	is_playing = true
	print("AudioManager: Playing music '", stream.resource_path, "'")

# دالة لتغيير مستوى الصوت بسلاسة (Fade)
func fade_to(target_volume_db: float, duration: float = 0.5):
	if not is_playing: return
	if active_volume_tween and active_volume_tween.is_valid():
		active_volume_tween.kill() # أوقف الأنيميشن القديم فوراً
	
	active_volume_tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	active_volume_tween.tween_property(music_player, "volume_db", target_volume_db, duration)
	print("AudioManager: Fading volume to ", target_volume_db, " dB")
	
# =============================================================================
# --- الدالة الجديدة لإيقاف الموسيقى ---
# =============================================================================
func stop_music(fade_out_duration: float = 0.5):
	if not is_playing:
		return

	print("AudioManager: Stopping music with fade out...")
	
	# 1. قم بإيقاف أي أنيميشن صوت حالي
	if active_volume_tween and active_volume_tween.is_valid():
		active_volume_tween.kill()
		
	# 2. أنشئ أنيميشن جديد لتلاشي الصوت إلى الصفر (صامت)
	var fade_out_tween = create_tween()
	fade_out_tween.tween_property(music_player, "volume_db", -80.0, fade_out_duration)
	
	# 3. انتظر حتى ينتهي التلاشي
	await fade_out_tween.finished
	
	# 4. الآن فقط، بعد أن أصبح الصوت صامتاً، قم بإيقاف المشغل وإعادة تعيين الحالة
	music_player.stop()
	is_playing = false
	current_music_stream = null
	print("AudioManager: Music stopped and state reset.")
