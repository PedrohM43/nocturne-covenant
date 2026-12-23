# GDScript de diagnostico dos assets de animacao e VFX.
# Confirma que cada folha carrega, mede a celula e, quando a folha tem
# import quebrado, aparece no log em vez de virar placeholder no jogo.
# Uso: godot --headless --path . --script res://tools/check_fx.gd
extends SceneTree

const VFX := ["card_fire", "card_aegis", "card_toxic", "card_dagger",
	"card_void", "card_mend", "card_execute", "card_blood", "card_slash_void",
	"slash_ember_sheet", "death_crimson", "death_abyss", "break_seal", "victory_rays",
	"defeat_ash", "epiphany", "boss_death"]
# Ego Skills ainda opcionais: a ausencia cai no corte de aco sem quebrar o jogo,
# mas o diagnostico acusa para a folha nao ficar faltando sem aviso.
const VFX_EGO := ["ego_kaelen", "ego_sera", "ego_vex"]
const ENEMY_IDLES := ["sentinela_oca", "acolito_da_fenda", "eco_rastejante",
	"predador_da_espiral", "cavaleiro_sem_nome", "guardiao_do_abismo",
	"horror_da_mare", "arauto_da_mare_zero", "sovereign_eclipse",
	"eclipse_inquisitor", "abyss_devourer", "abissal_sentinela_oca",
	"abissal_eco_rastejante", "abissal_predador_da_espiral",
	"abissal_horror_da_mare"]
const HERO_IDLES := ["kaelen", "rinne", "vex", "sera"]

var bad := 0


func _check(path: String, frames: int) -> void:
	if not ResourceLoader.exists(path):
		print("MISSING ", path)
		bad += 1
		return
	var tex := load(path) as Texture2D
	if tex == null:
		print("NULL    ", path)
		bad += 1
		return
	var size := tex.get_size()
	var fw := size.x / float(frames)
	print("ok %-58s %s  cell=%dx%d" % [path, size, int(fw), int(size.y)])
	if fw < 64.0 or size.y < 64.0:
		print("  CELULA SUSPEITA")
		bad += 1


func _init() -> void:
	for k in VFX:
		_check("res://assets/fx/%s.webp" % k, 6)
	for k in VFX_EGO:
		_check("res://assets/fx/%s.webp" % k, 6)
	for k in ENEMY_IDLES:
		_check("res://assets/anim/enemies/%s_idle.webp" % k, 4)
	for k in HERO_IDLES:
		_check("res://assets/anim/heroes/%s_idle.webp" % k, 4)
	print("BAD=", bad)
	quit(0 if bad == 0 else 1)
