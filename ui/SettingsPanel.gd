class_name SettingsPanel
## يبني عناصر الإعدادات داخل صندوق


static func build(box: VBoxContainer) -> void:
	_option(box, "جودة الرسوم", "quality", ["منخفضة", "متوسطة", "عالية جداً"], [0, 1, 2])
	_option(box, "حد الإطارات", "fps_cap", ["30", "60", "120", "بدون حد"], [30, 60, 120, 0])
	_check(box, "توهج الإضاءة (Bloom)", "bloom")
	_slider(box, "قوة التوهج", "bloom_strength", 0.2, 1.6)
	_check(box, "ظلال التلامس (بديل SSAO)", "contact_shadows")
	_check(box, "ألوان سينمائية (ACES)", "aces")
	_slider(box, "حساسية الكاميرا واللمس", "sensitivity", 0.4, 2.0)
	_slider(box, "الصوت", "volume", 0.0, 1.0)
	_option(box, "اللغة", "language", ["العربية", "English"], ["ar", "en"])


static func _line(box: VBoxContainer, text: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	box.add_child(row)
	var l := UiKit.label(row, text, 18)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return row


static func _option(box: VBoxContainer, text: String, key: String, names: Array, values: Array) -> void:
	var option := OptionButton.new()
	option.custom_minimum_size = Vector2(190, 48)
	for n in names:
		option.add_item(n)
	option.select(maxi(0, values.find(Settings.get_value(key))))
	option.item_selected.connect(func(i: int) -> void: Settings.set_value(key, values[i]))
	_line(box, text).add_child(option)


static func _check(box: VBoxContainer, text: String, key: String) -> void:
	var check := CheckButton.new()
	check.button_pressed = Settings.get_value(key)
	check.toggled.connect(func(on: bool) -> void: Settings.set_value(key, on))
	_line(box, text).add_child(check)


static func _slider(box: VBoxContainer, text: String, key: String, low: float, high: float) -> void:
	var slider := HSlider.new()
	slider.min_value = low
	slider.max_value = high
	slider.step = 0.05
	slider.value = Settings.get_value(key)
	slider.custom_minimum_size = Vector2(190, 40)
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slider.value_changed.connect(func(v: float) -> void: Settings.set_value(key, v))
	_line(box, text).add_child(slider)
