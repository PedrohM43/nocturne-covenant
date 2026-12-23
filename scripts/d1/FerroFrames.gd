extends RefCounted
## As onze chaves da V2, oito intermediários do Muse e a horizontal recuperada.
## Os inícios antes do contato são frações da preparação, em 28 partes.
## A pose 05b faria a lâmina inverter a direção antes de alcançar o ápice.
const NAMES := ["01","01b","02","02b","03","03b","04","04b","05","06","06b","07c","07b","08","09c","10c","10b","11","11b","12"]
const STARTS := [0.0,4.5,6.5,8.25,9.75,11.4,12.8,14.0,15.5,17.0,20.0,21.0,22.0,23.0,24.0,25.5,26.7]
const CONTACT := 17
const HORIZONTAL := 14
# Referências da textura inteira. Bota traseira, centro do rosto e meio da lâmina.
const HEEL := [
	Vector2(224,985),Vector2(253,989),Vector2(247,985),Vector2(255,989),
	Vector2(256,985),Vector2(253,989),Vector2(262,985),Vector2(264,989),
	Vector2(267,985),Vector2(255,985),Vector2(258,989),Vector2(267,1050),
	Vector2(254,989),Vector2(270,985),Vector2(250,978),Vector2(250,978),
	Vector2(141,978),Vector2(138,978),Vector2(151,989),Vector2(229,976)
]
const FACE := [
	Vector2(472,349),Vector2(499,346),Vector2(483,351),Vector2(488,349),
	Vector2(485,349),Vector2(470,339),Vector2(496,353),Vector2(500,354),
	Vector2(484,366),Vector2(476,358),Vector2(503,381),Vector2(480,433),
	Vector2(515,380),Vector2(496,376),Vector2(492,328),Vector2(530,347),
	Vector2(508,376),Vector2(493,397),Vector2(493,401),Vector2(480,327)
]
const EDGE := [
	Vector2(699,770),Vector2(804,672),Vector2(749,484),Vector2(731,340),
	Vector2(691,276),Vector2(632,218),Vector2(625,224),Vector2(519,164),
	Vector2(421,253),Vector2(394,214),Vector2(491,161),Vector2(611,196),
	Vector2(755,165),Vector2(816,234),Vector2(934,361),Vector2(821,723),
	Vector2(763,787),Vector2(742,797),Vector2(735,794),Vector2(719,747)
]

static func index_at(t: float, beat: float, recovery: float, horizontal: bool) -> int:
	if t+0.00001 < beat:
		var phase := t/beat*28.0
		for i in range(STARTS.size()-1,-1,-1):
			if phase >= STARTS[i] and (horizontal or i!=HORIZONTAL):
				return i
	var elapsed := t-beat
	if elapsed < 0.164:
		return CONTACT
	return CONTACT+1 if elapsed < recovery else CONTACT+2
