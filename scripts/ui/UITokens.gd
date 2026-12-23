# GDScript | scripts/ui/UITokens.gd | Fonte unica de cor, forma e espaco da UI.
# Nenhum hex fora deste arquivo: o resto da camada visual consome estes tokens.
# Valores fixados pela Style Bible; mudar aqui muda a tela inteira de uma vez.
class_name UITokens
extends RefCounted

# --- Planos de valor -------------------------------------------------------
# O campo e a superficie mais clara da tela; o chrome fica abaixo, o void abaixo de tudo.
static var PLANE_VOID := Color("#0B0A0D")
static var PLANE_CHROME := Color("#17141A")
static var PLANE_CARD := Color("#15131C")
static var PLANE_STAGE := Color("#6B6477")
static var PLANE_STAGE_FAR := Color("#2A2630")

# --- Cor por dono ---------------------------------------------------------
# Cada cor tem um significado unico; repetir o dono em decoracao destroi a leitura.
# Jade musgo: o verde neon antigo era o ponto mais saturado da tela.
static var HP_ALLY := Color("#5C8F6E")
static var HP_ENEMY := Color("#B03A46")
static var ARCANE := Color("#5A8FD6")
static var ACCENT := Color("#C9A54B")
static var ACCENT_LIGHT := Color("#E8C877")
static var TEXT := Color("#F2ECE2")
static var TEXT_2 := Color("#BDB3A6")
static var TEXT_3 := Color("#7E7468")
static var STATUS_CORROSION := Color("#B06BE0")
static var CLEAR := Color(0, 0, 0, 0)


# Mesma cor com outro alfa: evita repetir literal so para variar a opacidade.
static func with_alpha(color: Color, alpha: float) -> Color:
	return Color(color.r, color.g, color.b, alpha)


# Brilho do card em destaque: branco um pouco quente, sem estourar o retrato.
static func glow_tint(amount: float) -> Color:
	return Color(1.0 + amount * 0.12, 1.0 + amount * 0.11, 1.0 + amount * 0.14, 1.0)


# Tinta do quadro de VFX: puxa a cor do efeito para o branco frio da folha.
static func effect_tint(col: Color, alpha: float) -> Color:
	return Color(0.86 + col.r * 0.14, 0.88 + col.g * 0.12, 0.95, alpha)

# --- Tipografia -----------------------------------------------------------
static var FONT_META := 12
static var FONT_BODY := 14
static var FONT_UNIT := 18
static var FONT_TITLE := 28

# --- Forma ----------------------------------------------------------------
# Uma linguagem so: retangulo reto, fio de 1 px, marca de canto em losango 3x3.
static var RADIUS := 2
static var BORDER := 1
static var BORDER_SELECTED := 2
static var CORNER_MARK := 3

# --- Sombra ---------------------------------------------------------------
# Um nivel so, e so em card elevado e modal.
static var SHADOW_COLOR := Color(0.0, 0.0, 0.0, 0.45)
static var SHADOW_SIZE := 8
static var SHADOW_OFFSET := Vector2(0.0, 2.0)

# --- Espaco ---------------------------------------------------------------
static var GAP := 10
static var PAD := 12
static var GUTTER := 16
static var TRACK_MIN := 2


# Encaixa um tamanho de fonte na escala de quatro degraus.
# Serve para receber numeros legados (8..30) sem criar um degrau novo.
static func font_step(size: int) -> int:
	if size <= 12:
		return FONT_META
	if size <= 15:
		return FONT_BODY
	if size <= 20:
		return FONT_UNIT
	return FONT_TITLE


# Encaixa um espacamento na grade de 4 px, preservando o sinal.
static func snap(value: float) -> float:
	if is_zero_approx(value):
		return 0.0
	var passo := roundf(absf(value) / 4.0) * 4.0
	passo = maxf(passo, 4.0)
	return passo if value > 0.0 else -passo
