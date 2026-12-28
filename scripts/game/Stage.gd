class_name Stage
## إضاءة وأجواء المشهد المشتركة بين القائمة والمراحل


static func create(parent: Node3D, style := "dark") -> Environment:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.035, 0.04, 0.065)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.70, 0.72, 0.84)
	env.ambient_light_energy = 1.35
	var light := style == "light"
	if light:
		env.ambient_light_color = Color(0.93, 0.91, 0.90)
		env.ambient_light_energy = 0.36
	Settings.apply_environment(env)
	var world := WorldEnvironment.new()
	world.environment = env
	parent.add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, 32, 0)
	sun.light_color = Color(0.92, 0.93, 1.0)
	sun.light_energy = 0.75
	sun.shadow_enabled = Settings.get_value("quality") > 0
	sun.directional_shadow_max_distance = 25
	if light:
		# الغرفة النهارية تُضاء بمصابيحها؛ الشمس تعبئة خفيفة بلا ظلال
		sun.light_energy = 0.12
		sun.shadow_enabled = false
	parent.add_child(sun)
	return env
