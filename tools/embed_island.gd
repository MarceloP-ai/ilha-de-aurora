extends SceneTree
## Embute a ilha gerada na main.tscn (sem editor).
## Uso: godot --headless --path . -s res://tools/embed_island.gd
## A ilha (células do GridMap, base) é montada em _ready
## em tempo de execução; este script instancia a cena, espera um
## quadro (para o _ready rodar — ele é idempotente) e salva a cena
## empacotada de volta, para que a LightmapGI possa ser assada no
## editor depois — o bake precisa da geometria salva na cena, não
## gerada em runtime. As nuvens continuam só em runtime.
## IMPORTANTE: em modo embed os adereços NÃO são construídos
## (flag ilha_de_aurora/embed_mode): o pack achata os filhos
## criados em runtime e salva nós lixo na cena. Os adereços são
## sempre construídos em runtime pelo _ready do jogo.

var _root: Node = null
var _done := false

func _initialize() -> void:
	ProjectSettings.set_setting("ilha_de_aurora/embed_mode", true)
	var packed: PackedScene = load("res://scenes/main.tscn")
	if packed == null:
		push_error("embed_island: não consegui carregar main.tscn")
		quit(1)
		return
	_root = packed.instantiate()
	get_root().add_child(_root)

func _process(_delta: float) -> bool:
	if _done or _root == null:
		return true
	_done = true
	var grid: GridMap = _root.get_node("GridMap")
	print("embed_island: células GridMap=", grid.get_used_cells().size())
	print("embed_island: tem BaseIlha=", _root.has_node("BaseIlha"), " tem Pedra1=", _root.has_node("Pedra1"))
	var out := PackedScene.new()
	var perr := out.pack(_root)
	print("embed_island: pack err=", perr)
	var serr := ResourceSaver.save(out, "res://scenes/main.tscn")
	print("embed_island: save err=", serr)
	quit(0 if serr == OK else 1)
	return true
