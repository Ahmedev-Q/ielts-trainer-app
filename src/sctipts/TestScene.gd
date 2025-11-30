extends Control

func _ready():
	# ربط الإشارة من RichTextLabel
	$RichTextLabel.meta_hover_started.connect(_on_meta_hover_started)
	$RichTextLabel.meta_hover_ended.connect(_on_meta_hover_ended)

func _on_meta_hover_started(meta):
	print("HOVER STARTED! Meta data is: ", meta)

func _on_meta_hover_ended(meta):
	print("HOVER ENDED! Meta data is: ", meta)
