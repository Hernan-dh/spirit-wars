extends RefCounted
## Material construction shared by battlefield and unit authoring.

static func material(color: String, roughness: float, emission: float, metallic: float) -> StandardMaterial3D:
	var result := StandardMaterial3D.new()
	result.albedo_color = Color(color)
	result.roughness = roughness
	result.metallic = metallic
	if emission > 0.0:
		result.emission_enabled = true
		result.emission = Color(color)
		result.emission_energy_multiplier = emission
	return result
