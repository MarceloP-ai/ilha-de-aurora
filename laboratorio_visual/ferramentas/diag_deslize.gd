extends SceneTree
## Diagnóstico da Etapa 5: reproduz o deslize da sonda a
## (25,3, 3,9) -> (31,3, 4,5) com a lógica EXATA do motor
## (SPEED 5,0, cápsula r=0,325 h=2,21) e regista posição,
## velocidade e a normal do contacto quando está na parede.

const SPEED := 5.0
const GRAVITY := 20.0

var _sonda: CharacterBody3D
var _t := 0.0
var _log_t := 0

func _init() -> void:
	var packed := load("res://laboratorio_visual/ilha/Exploracao.tscn") as PackedScene
	var inst := packed.instantiate()
	root.add_child(inst)
	for i in range(30):
		await process_frame
	var nino := inst.get_node_or_null("Ilha/Nino") as CharacterBody3D
	if nino != null:
		nino.position = Vector3(-10, 1.0, 10)
		nino.velocity = Vector3.ZERO
	_sonda = CharacterBody3D.new()
	_sonda.name = "SondaDiag"
	var cs := CollisionShape3D.new()
	var forma := CapsuleShape3D.new()
	forma.radius = 0.325
	forma.height = 2.21
	cs.shape = forma
	cs.position = Vector3(0, 1.105, 0)
	_sonda.add_child(cs)
	_sonda.position = Vector3(25.3, 1.0, 3.9)
	inst.add_child(_sonda)
	print("diag_deslize: sonda a (25,3, 3,9), alvo (31,3, 4,5)")

func _physics_process(delta: float) -> bool:
	# SceneTree/MainLoop: devolver true TERMINA o ciclo — por
	# isso aqui devolve-se sempre false (continuar).
	if _sonda == null:
		return false
	_t += delta
	_log_t += 1
	var alvo := Vector3(31.3, 1.0, 4.5)
	var d := alvo - _sonda.position
	var dh := Vector3(d.x, 0, d.z)
	var dist_h := dh.length()
	var dir := dh.normalized() if dist_h > 0.05 else Vector3.ZERO
	_sonda.velocity.x = dir.x * SPEED
	_sonda.velocity.z = dir.z * SPEED
	if _sonda.is_on_floor():
		_sonda.velocity.y = -0.5
	else:
		_sonda.velocity.y -= GRAVITY * delta
	_sonda.move_and_slide()
	if _log_t % 30 == 0:
		var extra := ""
		if _sonda.is_on_wall():
			var c := _sonda.get_slide_collision(0)
			var n: Vector3 = c.get_normal()
			var col: Object = c.get_collider()
			var caminho := str(col.get_path()) if col is Node else str(col)
			extra = " PAREDE normal=%s collider=%s" % [str(n), caminho]
		print("diag_deslize: t=%.1f pos=%s vel=%s chão=%s parede=%s%s" % [
			_t, str(_sonda.position), str(_sonda.velocity),
			str(_sonda.is_on_floor()), str(_sonda.is_on_wall()), extra])
	if _t >= 6.0:
		print("diag_deslize: FIM pos=", _sonda.position)
		quit(0)
	return false
