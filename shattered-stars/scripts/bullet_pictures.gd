class_name BulletPictures
extends TextureRect
## The three kinds of bullet one above the other, drawn by the game's own shader so that they
## always look as they do in play.

const CARDS: Array[Bullets.Card] = [Bullets.Card.SHOT, Bullets.Card.ARMED, Bullets.Card.ENEMY]
const COLORS: Array[Color] = [Bullets.PLAYER_COLOR, Bullets.ARMED_COLOR, Bullets.ENEMY_COLOR]
## Metres between one and the next.
const APART := 1.0
## Tail lengths in metres.
const TAILS: Array[float] = [1.4, 0.8, 0.0]

var _view := SubViewport.new()
var _material := ShaderMaterial.new()
var _now := 0.0


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	expand_mode = EXPAND_IGNORE_SIZE
	# Drawn on black and then added, so the glow has no edge.
	var adding := CanvasItemMaterial.new()
	adding.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = adding
	_view.own_world_3d = true
	_view.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	add_child(_view)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = APART * CARDS.size()
	camera.rotation.x = -PI / 2.0
	camera.position.y = 5.0
	camera.environment = Environment.new()
	camera.environment.background_mode = Environment.BG_COLOR
	camera.environment.background_color = Color.BLACK
	_view.add_child(camera)
	_material.shader = Bullets.SHADER
	var card := PlaneMesh.new()
	card.size = Vector2.ONE
	card.material = _material
	var cards := MultiMeshInstance3D.new()
	cards.multimesh = MultiMesh.new()
	cards.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	cards.multimesh.use_colors = true
	cards.multimesh.use_custom_data = true
	cards.multimesh.mesh = card
	cards.multimesh.instance_count = CARDS.size()
	cards.custom_aabb = AABB(Vector3(-10, -10, -10), Vector3(20, 20, 20))
	for i in CARDS.size():
		# Flying right. Bullets explains what goes where.
		cards.multimesh.set_instance_transform(i, Transform3D(Vector3(1.0, 0.0, TAILS[i]),
				Vector3(0.0, 0.0, 1.0), Vector3.ZERO,
				Vector3(0.45, 0.0, (i - (CARDS.size() - 1) / 2.0) * APART)))
		cards.multimesh.set_instance_color(i, COLORS[i])
		cards.multimesh.set_instance_custom_data(i, Color(CARDS[i], 0.3, 0.0, 1.0))
	_view.add_child(cards)
	texture = _view.get_texture()
	resized.connect(_fit)
	_fit()


func _process(delta: float) -> void:
	_now += delta
	_material.set_shader_parameter("now", _now)


## As sharp as the window it is shown in.
func _fit() -> void:
	_view.size = Vector2i((size * get_viewport().get_final_transform().get_scale()).ceil()).max(Vector2i.ONE)
