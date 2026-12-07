extends RefCounted
## Shared immutable material resources for procedural survivor meshes.
## The small generated fabric texture is original and ships without external dependencies.
static var _cache: Dictionary = {}
static var _fabric: ImageTexture


static func material(color: Color, textile: bool = false) -> StandardMaterial3D:
	var key := [color, textile]
	if not _cache.has(key):
		var finish := StandardMaterial3D.new()
		finish.albedo_color = color
		finish.roughness = 0.94
		if textile:
			finish.albedo_texture = _fabric_texture()
			finish.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		_cache[key] = finish
	return _cache[key]


static func _fabric_texture() -> ImageTexture:
	if _fabric != null:
		return _fabric
	var image := Image.create(64, 64, false, Image.FORMAT_RGB8)
	var random := RandomNumberGenerator.new()
	random.seed = 1771
	for y: int in range(64):
		for x: int in range(64):
			var thread := 0.025 if (x + y) % 2 == 0 else -0.025
			var warp := sin(float(x) * TAU / 8.0) * 0.025
			var weft := cos(float(y) * TAU / 16.0) * 0.028
			var shade := clampf(0.92 + thread + warp + weft + random.randf_range(-0.025, 0.025), 0.75, 1.0)
			image.set_pixel(x, y, Color(shade, shade, shade))
	image.generate_mipmaps()
	_fabric = ImageTexture.create_from_image(image)
	return _fabric
