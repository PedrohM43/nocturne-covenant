extends Node

const CHARACTERS := {
	"kaelen": {
		"id": "kaelen",
		"name": "Kaelen Vance",
		"short": "Kaelen",
		"title": "Carrasco Silencioso",
		"role": "Dano Físico e Execução",
		"accent": Color(0.86, 0.28, 0.34),
		"portrait": "res://assets/portraits/kaelen.webp",
		"bio": "Antigo executor da Vigília da Ordem. Sobreviveu à primeira Maré Zero carregando a lâmina que selou seu próprio esquadrão.",
		"secret": "Ele ainda escuta os nomes dos condenados sempre que a chama do farol oscila.",
		"likes": ["cafe_preto", "pedra_amolar"],
		"hates": ["lirio_cinzento"],
		"stance_icon": "◆",
		"ego_skill": {
			"name": "Sentença da Maré Zero",
			"cost_ep": 5,
			"kind": "attack",
			"damage": 34,
			"tenacity_dmg": 4,
			"heal": 10,
			"desc": "Destrói 4 de Tenacidade do alvo e causa 34 + 3 por Postura de dano (+14 se o alvo já estiver QUEBRADO ou com ≤50% do PV). Cura 10 PV do esquadrão. Supremas não recebem o bônus de EXPOSTO."
		},
		"potentials": [
			{"name": "Fio do Carrasco", "cost": 20, "desc": "+2 de Dano por golpe em todas as cartas de Kaelen."},
			{"name": "Ego Desperto", "cost": 35, "desc": "Reduz em 1 EP o custo da Suprema 'Sentença da Maré Zero'."},
			{"name": "Postura da Névoa Negra", "cost": 50, "desc": "Inicia combates com 2 acúmulos de Postura (+4 Dano no 1º ataque)."}
		]
	},
	"sera": {
		"id": "sera",
		"name": "Seraphina \"Sera\" Noctis",
		"short": "Sera",
		"title": "Herege do Véu",
		"role": "Magia Sombria e Compra",
		"accent": Color(0.68, 0.42, 0.94),
		"portrait": "res://assets/portraits/sera.webp",
		"bio": "Erudita banida dos arquivos sagrados por decifrar os cantos da Espiral. Usa o próprio colapso mental como combustível arcano.",
		"secret": "Metade da sua memória foi trocada por um pacto com o Véu para impedir o apagamento da cidade.",
		"likes": ["grimorio_lacrado", "vinho_carmim"],
		"hates": ["selos_ordem"],
		"stance_icon": "✦",
		"ego_skill": {
			"name": "Réquiem do Véu Abissal",
			"cost_ep": 5,
			"kind": "aoe_attack",
			"damage": 25,
			"vulnerable": 3,
			"tenacity_dmg": 3,
			"draw": 2,
			"desc": "Aplica 3 de Vulnerável e destrói 3 de Tenacidade em TODOS os inimigos, causa 25 + 2 por Postura de dano em todos e compra 2 cartas. Supremas não recebem o bônus de EXPOSTO."
		},
		"potentials": [
			{"name": "Tinta Proibida", "cost": 20, "desc": "+2 de Dano por golpe e +2 de Escudo nas cartas de Sera."},
			{"name": "Ego do Eclipse", "cost": 35, "desc": "Reduz em 1 EP o custo da Suprema 'Réquiem do Véu Abissal'."},
			{"name": "Epifania Sombria", "cost": 50, "desc": "+20% de chance extra de despertar Epifania (0 PA) a cada turno."}
		]
	},
	"rinne": {
		"id": "rinne",
		"name": "Rinne Tachibana",
		"short": "Rinne",
		"title": "Sentinela de Cinzas",
		"role": "Escudo e Controle de Estresse",
		"accent": Color(0.28, 0.78, 0.88),
		"portrait": "res://assets/portraits/rinne.webp",
		"bio": "Guardiã dos muros de Véspera. Mantém o grupo inteiro lúcido enquanto o pesadelo tenta despedaçar suas mentes.",
		"secret": "A fita escarlate em seu cabelo pertenceu à sua irmã desaparecida na Terceira Fenda.",
		"likes": ["cha_ervas", "fita_escarlate"],
		"hates": ["dado_viciado"],
		"stance_icon": "❖",
		"ego_skill": {
			"name": "Bastião Eterno de Kurogane",
			"cost_ep": 4,
			"kind": "support",
			"shield": 28,
			"stress_heal": 35,
			"heal": 8,
			"desc": "Concede 28 + 3 por Postura de Escudo, cura 8 PV, reduz 35 de Estresse de todos e encerra o Colapso dos aliados. Indisponível se Rinne estiver em Colapso."
		},
		"potentials": [
			{"name": "Aço Temperado", "cost": 20, "desc": "+3 de Escudo permanente em todas as habilidades de Rinne."},
			{"name": "Âncora Radiante", "cost": 35, "desc": "Reduz em 1 EP o custo da Suprema 'Bastião Eterno de Kurogane'."},
			{"name": "Juramento da Vigília", "cost": 50, "desc": "Inicia todo combate com +2 EP (Pontos de Ego) carregados."}
		]
	},
	"vex": {
		"id": "vex",
		"name": "Vespera \"Vex\" Kurosawa",
		"short": "Vex",
		"title": "Sombra Risonha",
		"role": "Combos Custo 0 e Corrosão",
		"accent": Color(0.88, 0.34, 0.72),
		"portrait": "res://assets/portraits/vex.webp",
		"bio": "Batedora e ladra de relíquias que sorri diante do abismo. Trata cada incursão como uma aposta com a própria sanidade.",
		"secret": "Ela ri alto na frente do horror porque percebeu que o silêncio da Espiral devora quem hesita.",
		"likes": ["dado_viciado", "doce_amargo"],
		"hates": ["diario_vigilia"],
		"stance_icon": "♪",
		"ego_skill": {
			"name": "Dança das Mil Sombras",
			"cost_ep": 4,
			"kind": "multi_attack",
			"damage": 7,
			"hits": 4,
			"corrosion": 6,
			"tenacity_dmg": 4,
			"ap_gain": 1,
			"desc": "Destrói 4 de Tenacidade do alvo e golpeia 4 vezes, causando 7 + 1 por Postura de dano em cada golpe. Se o alvo sobreviver, aplica 6 de Corrosão. Ganha +1 PA. Supremas não recebem o bônus de EXPOSTO."
		},
		"potentials": [
			{"name": "Veneno Destilado", "cost": 20, "desc": "+2 de Dano e +1 Corrosão extra nas cartas de Vex."},
			{"name": "Truque de Ego", "cost": 35, "desc": "Reduz em 1 EP o custo da Suprema 'Dança das Mil Sombras'."},
			{"name": "Passo Fantasma", "cost": 50, "desc": "Jogar cartas custo 0 concede +2 Escudo automático."}
		]
	}
}

const CHAR_ORDER: Array[String] = ["kaelen", "sera", "rinne", "vex"]

const GIFTS := {
	"cafe_preto": {"id": "cafe_preto", "name": "Café Preto Frio", "rarity": "Comum", "price": 35, "desc": "Amargo e forte, servido sem açúcar nas rondas da madrugada."},
	"pedra_amolar": {"id": "pedra_amolar", "name": "Pedra de Amolar Antiga", "rarity": "Comum", "price": 35, "desc": "Pedra cinzenta marcada por décadas de aço e sangue seco."},
	"lirio_cinzento": {"id": "lirio_cinzento", "name": "Lírio Cinzento", "rarity": "Incomum", "price": 45, "desc": "Flor pálida que só brota sobre sepulturas próximas à névoa."},
	"grimorio_lacrado": {"id": "grimorio_lacrado", "name": "Grimório Lacrado", "rarity": "Raro", "price": 60, "desc": "Tratado proibido cujas páginas sussurram quando abertas à meia-noite."},
	"vinho_carmim": {"id": "vinho_carmim", "name": "Vinho Carmesim", "rarity": "Incomum", "price": 45, "desc": "Taça escura reservada para brindes antes de missões sem volta."},
	"selos_ordem": {"id": "selos_ordem", "name": "Selos da Ordem", "rarity": "Comum", "price": 35, "desc": "Pergaminhos burocráticos da antiga igreja que ruiu na Maré Zero."},
	"cha_ervas": {"id": "cha_ervas", "name": "Chá de Ervas Calmante", "rarity": "Comum", "price": 35, "desc": "Infusão quente que silencia tremores e pesadelos recorrentes."},
	"fita_escarlate": {"id": "fita_escarlate", "name": "Fita Escarlate", "rarity": "Raro", "price": 60, "desc": "Tecido delicado preservado intacto apesar das cinzas da cidade."},
	"dado_viciado": {"id": "dado_viciado", "name": "Dado Viciado de Osso", "rarity": "Incomum", "price": 45, "desc": "Sempre cai do lado mais cruel — ou mais lucrativo."},
	"doce_amargo": {"id": "doce_amargo", "name": "Doce Amargo de Cinzas", "rarity": "Comum", "price": 35, "desc": "Confeito escuro vendido nos becos do porto de Véspera."},
	"diario_vigilia": {"id": "diario_vigilia", "name": "Diário da Vigília", "rarity": "Raro", "price": 60, "desc": "Registro rígido de regras e culpas que ninguém quer lembrar."}
}

const RELICS := {
	"lantern_shard": {
		"id": "lantern_shard",
		"name": "Estilhaço do Farol",
		"price": 110,
		"desc": "Cura 10 PV do esquadrão ao vencer cada combate."
	},
	"cold_compass": {
		"id": "cold_compass",
		"name": "Bússola Fria",
		"price": 130,
		"desc": "+1 Energia (PA) no Turno 1 de todo combate."
	},
	"velvet_blindfold": {
		"id": "velvet_blindfold",
		"name": "Venda de Veludo",
		"price": 115,
		"desc": "Reduz em 25% todo Estresse ganho pelo esquadrão."
	},
	"obsidian_fang": {
		"id": "obsidian_fang",
		"name": "Presa de Obsidiana",
		"price": 125,
		"desc": "Todas as cartas de Ataque causam +2 de dano adicional por golpe."
	},
	"cracked_hourglass": {
		"id": "cracked_hourglass",
		"name": "Ampulheta Rachada",
		"price": 105,
		"desc": "Compra +1 carta no Turno 1 de cada combate."
	},
	"ash_rosary": {
		"id": "ash_rosary",
		"name": "Rosário de Cinzas",
		"price": 120,
		"desc": "Inicia todo turno do jogador com +4 de Escudo."
	},
	"salt_seal": {
		"id": "salt_seal",
		"name": "Selo de Sal",
		"price": 110,
		"desc": "Concede +3 de Escudo no início de cada turno (acumula com o Rosário de Cinzas)."
	},
	"withered_heart": {
		"id": "withered_heart",
		"name": "Coração Seco",
		"price": 105,
		"desc": "Ao ser obtido, concede +6 PV Máximo ao esquadrão na incursão."
	},
	"mirror_shard": {
		"id": "mirror_shard",
		"name": "Estilhaço de Espelho",
		"price": 125,
		"desc": "Compra +1 carta no início de cada turno."
	},
	"grave_lantern": {
		"id": "grave_lantern",
		"name": "Lanterna do Túmulo",
		"price": 130,
		"desc": "A primeira carta de Ataque de cada combate causa +8 de dano por golpe."
	},
	"salt_tears": {
		"id": "salt_tears",
		"name": "Lágrimas de Sal",
		"price": 115,
		"desc": "Cura 8 PV do esquadrão ao vencer cada combate (acumula com o Estilhaço do Farol)."
	},
	"glass_tooth": {
		"id": "glass_tooth",
		"name": "Dente de Vidro",
		"price": 125,
		"desc": "Cartas de custo 0 causam +4 de dano por golpe."
	},
	"cracked_chalice": {
		"id": "cracked_chalice",
		"name": "Cálice Rachado",
		"price": 120,
		"desc": "A primeira carta de Ataque de cada turno causa +4 de dano por golpe."
	},
	"thorn_crown": {
		"id": "thorn_crown",
		"name": "Coroa de Espinhos",
		"price": 135,
		"desc": "+1 de dano nas cartas de Ataque por 15 de Estresse médio do esquadrão (máximo +4)."
	},
	"veil_mantle": {
		"id": "veil_mantle",
		"name": "Manto de Névoa",
		"price": 140,
		"desc": "+1 de Escudo no início de cada turno por 20 de Estresse médio do esquadrão (máximo +5)."
	},
	"eclipse_crown": {
		"id": "eclipse_crown",
		"name": "Coroa do Eclipse",
		"price": 165,
		"desc": "[Chefe] +1 Energia (PA) máxima todo turno. Inicia combates com +6 Estresse."
	},
	"covenant_ring": {
		"id": "covenant_ring",
		"name": "Anel do Pacto",
		"price": 145,
		"desc": "No início de todo combate, ganha +10 Escudo e reduz 12 de Estresse."
	}
}

# Peso no sorteio do mercador: reliquias de chefe aparecem com menos frequencia.
const RELIC_WEIGHTS := {
	"eclipse_crown": 1,
	"covenant_ring": 2
}


static func relic_weight(relic_id: String) -> int:
	return int(RELIC_WEIGHTS.get(relic_id, 3))

const BUILDINGS := {
	"beacon_tower": {
		"id": "beacon_tower",
		"name": "Torre do Farol",
		"icon": "🔥",
		"max_level": 3,
		"costs": [35, 60, 90],
		"desc": "Fortalece a chama protetora de Véspera: +14 PV Máx para o esquadrão por nível e +8 pontos de Esperança ao evoluir (máx. 100)."
	},
	"ash_tavern": {
		"id": "ash_tavern",
		"name": "Taverna das Cinzas",
		"icon": "🍷",
		"max_level": 3,
		"costs": [30, 55, 85],
		"desc": "Encontros Noturnos a sós com personagens, já disponíveis no Nível 1. A Bênção do Encontro dá +3/+4/+5 Dano/Escudo conforme o nível e +1 carta no primeiro turno."
	},
	"memory_forge": {
		"id": "memory_forge",
		"name": "Forja de Memórias",
		"icon": "⚒",
		"max_level": 3,
		"costs": [35, 60, 90],
		"desc": "+20 Estilhaços iniciais por nível e aprimora (+) automaticamente 1 carta por nível ao iniciar cada incursão."
	},
	"veil_garden": {
		"id": "veil_garden",
		"name": "Jardim do Véu",
		"icon": "🌙",
		"max_level": 3,
		"costs": [30, 55, 85],
		"desc": "Reduz todo Estresse sofrido em 8% por nível e colhe 1 Presente grátis para a mochila ao avançar o ciclo (qualquer nível)."
	}
}

const BUILDING_ORDER: Array[String] = ["ash_tavern", "beacon_tower", "memory_forge", "veil_garden"]

const PAIR_EVENTS := [
	{
		"id": "pair_kaelen_sera_veil",
		"char_a": "kaelen",
		"char_b": "sera",
		"title": "Cinzas sob o Farol",
		"scene": "Na mureta do cais, Sera folheia um pergaminho do Véu enquanto a chama azulada treme. Kaelen segura o punho da espada com força.",
		"lines": "Kaelen: \"Cada ritual seu abre mais uma rachadura na mente do esquadrão.\"\nSera: \"E cada corte seu sem entender a Maré só adia o inevitável, carrasco.\"",
		"choices": [
			{
				"label": "Aproximar os dois: \"Sem o aço do Kaelen e o Véu da Sera, nenhum de nós volta vivo.\"",
				"bond_delta": 22,
				"aff_a": 6,
				"aff_b": 6,
				"riv_a": 0,
				"riv_b": 0,
				"result": "Ambos desviam o olhar em silêncio, mas a hostilidade cede lugar a um respeito sombrio."
			},
			{
				"label": "Defender Kaelen: \"A segurança da mente do grupo vem antes dos seus experimentos.\"",
				"bond_delta": -15,
				"aff_a": 10,
				"aff_b": -4,
				"riv_a": 0,
				"riv_b": 12,
				"result": "Kaelen assente em aprovação fria. Sera fecha o grimório com um sorriso gélido."
			},
			{
				"label": "Incentivar a tensão: \"Usem essa raiva dentro da Espiral. Não quero paciência, quero resultados.\"",
				"bond_delta": -25,
				"aff_a": 0,
				"aff_b": 0,
				"riv_a": 10,
				"riv_b": 10,
				"result": "O ar entre os dois fica cortante como vidro. Ambos prometem provar seu valor à força."
			}
		]
	},
	{
		"id": "pair_rinne_vex_dice",
		"char_a": "rinne",
		"char_b": "vex",
		"title": "Aposta na Névoa",
		"scene": "No pátio interno de Véspera, Vex equilibra seu dado de osso entre os dedos enquanto Rinne verifica as bandagens das sentinelas.",
		"lines": "Vex: \"Se ficar séria demais, Rinne, a Espiral mastiga você inteira na primeira curva.\"\nRinne: \"E se você continuar apostando a vida do time por diversão, não haverá segunda curva.\"",
		"choices": [
			{
				"label": "Conciliar: \"O humor da Vex nos mantém acordados; a firmeza da Rinne nos mantém inteiros.\"",
				"bond_delta": 22,
				"aff_a": 6,
				"aff_b": 6,
				"riv_a": 0,
				"riv_b": 0,
				"result": "Vex ri baixo e guarda o dado; Rinne solta um suspiro mais leve."
			},
			{
				"label": "Apoiar Vex: \"Às vezes um golpe ousado salva mais vidas do que um escudo.\"",
				"bond_delta": -14,
				"aff_a": -4,
				"aff_b": 10,
				"riv_a": 12,
				"riv_b": 0,
				"result": "Vex pisca satisfeita. Rinne aperta os punhos, decepcionada com sua imprudência."
			},
			{
				"label": "Pressionar ambas: \"Briguem lá fora se quiserem — na Fenda, só o mais letal sobrevive.\"",
				"bond_delta": -25,
				"aff_a": 0,
				"aff_b": 0,
				"riv_a": 10,
				"riv_b": 10,
				"result": "As duas se encaram com frieza calculista antes de se afastarem em direções opostas."
			}
		]
	},
	{
		"id": "pair_kaelen_rinne_past",
		"char_a": "kaelen",
		"char_b": "rinne",
		"title": "Vigilantes da Muralha",
		"scene": "Sob a chuva fina do farol, Rinne entrega um pano seco a Kaelen para limpar a lâmina marcada por cinzas negras.",
		"lines": "Rinne: \"Você não dormiu de novo depois da última incursão.\"\nKaelen: \"Dormir traz os rostos de volta. Prefiro montar guarda.\"",
		"choices": [
			{
				"label": "Incentivar o apoio mútuo: \"Dividam o peso da vigília. Ninguém precisa sangrar sozinho.\"",
				"bond_delta": 24,
				"aff_a": 7,
				"aff_b": 7,
				"riv_a": 0,
				"riv_b": 0,
				"result": "Kaelen aceita o pano em silêncio e permanece ao lado de Rinne diante do fogo."
			},
			{
				"label": "Tomar partido de Rinne: \"Obedeça à sentinela e descanse, Kaelen. É uma ordem.\"",
				"bond_delta": -10,
				"aff_a": -2,
				"aff_b": 10,
				"riv_a": 10,
				"riv_b": 0,
				"result": "Rinne agradece, mas Kaelen lhe lança um olhar distante e ressentido."
			},
			{
				"label": "Desprezar o sentimentalismo: \"Compaixão é luxo de quem não conhece o fundo da Espiral.\"",
				"bond_delta": -22,
				"aff_a": 0,
				"aff_b": 0,
				"riv_a": 12,
				"riv_b": 12,
				"result": "Ambos endurecem o semblante. A cidade parece ainda mais fria esta noite."
			}
		]
	},
	{
		"id": "pair_sera_vex_secrets",
		"char_a": "sera",
		"char_b": "vex",
		"title": "Sussurros de Meia-Noite",
		"scene": "Nos arquivos apagados de Véspera, Vex surge das sombras segurando um selo roubado enquanto Sera observa um círculo arcano.",
		"lines": "Vex: \"Que gracinha, bruxinha. Escondendo segredos até do nosso Vigia?\"\nSera: \"Devolva isso antes que o eco devore seus dedos, ladra.\"",
		"choices": [
			{
				"label": "Mediar com calma: \"Troquem informações em vez de ameaças. As duas enxergam além da névoa.\"",
				"bond_delta": 22,
				"aff_a": 6,
				"aff_b": 6,
				"riv_a": 0,
				"riv_b": 0,
				"result": "Vex joga o selo para Sera com uma reverência sarcástica e passa a cooperar."
			},
			{
				"label": "Apoiar Sera: \"Devolva o selo agora, Vex. Isso não é brinquedo.\"",
				"bond_delta": -15,
				"aff_a": 10,
				"aff_b": -3,
				"riv_a": 0,
				"riv_b": 12,
				"result": "Sera agradece com um aceno elegante. Vex estreita os olhos com um sorriso venenoso."
			},
			{
				"label": "Incitar a rivalidade: \"Vamos ver quem descobre os segredos da Espiral primeiro.\"",
				"bond_delta": -25,
				"aff_a": 0,
				"aff_b": 0,
				"riv_a": 10,
				"riv_b": 10,
				"result": "Um pacto silencioso de competição perigosa nasce entre as duas."
			}
		]
	},
	{
		"id": "pair_kaelen_vex_coin",
		"char_a": "kaelen", "char_b": "vex",
		"title": "A moeda no degrau",
		"scene": "Vex empilha moedas na escada do Farol. Kaelen tira uma da pilha. No verso, alguém gravou o nome do irmão dele.",
		"lines": "Kaelen: Onde encontrou isso?\nVex: Na última balsa. Eu apostei com ele que voltava antes da maré. Vim pagar.",
		"choices": [
			{
				"label": "Pedir que Vex conte a Kaelen como foi a travessia.",
				"bond_delta": 22, "aff_a": 6, "aff_b": 6, "riv_a": 0, "riv_b": 0,
				"result": "Vex conta a história sem uma piada sequer. Ao amanhecer, Kaelen deixa a moeda na mão dela."
			},
			{
				"label": "Devolver a moeda a Kaelen e dispensar Vex.",
				"bond_delta": -15, "aff_a": 10, "aff_b": -4, "riv_a": 0, "riv_b": 12,
				"result": "Kaelen guarda a moeda junto ao peito. Vex recolhe as outras antes que o silêncio cobre juros."
			},
			{
				"label": "Propor outra aposta. Quem hesitar na Espiral perde a moeda.",
				"bond_delta": -25, "aff_a": 0, "aff_b": 0, "riv_a": 10, "riv_b": 10,
				"result": "Os dois aceitam. Kaelen passa a noite no pátio. Vex observa da janela, contando cada golpe."
			}
		]
	},
	{
		"id": "pair_rinne_sera_bell",
		"char_a": "rinne", "char_b": "sera",
		"title": "O sino debaixo da água",
		"scene": "Um sino toca no fundo da cisterna. A cada badalada uma lembrança de Rinne desaparece. Sera já molhou as mangas até os cotovelos.",
		"lines": "Rinne: Ontem eu sabia a voz da minha mãe.\nSera: Posso puxar o sino. Preciso que alguém se lembre de mim até eu voltar.",
		"choices": [
			{
				"label": "Segurar a lanterna enquanto Rinne repete o nome de Sera.",
				"bond_delta": 22, "aff_a": 6, "aff_b": 6, "riv_a": 0, "riv_b": 0,
				"result": "Sera emerge com um sino mudo. Rinne a abraça e, por um segundo, reconhece a voz que cantarolava para ela."
			},
			{
				"label": "Confiar no ritual de Sera e mandar Rinne embora.",
				"bond_delta": -15, "aff_a": -4, "aff_b": 10, "riv_a": 12, "riv_b": 0,
				"result": "O sino se cala. Rinne tranca a cisterna e guarda a única chave."
			},
			{
				"label": "Deixar que decidam qual das duas deve arriscar uma memória.",
				"bond_delta": -25, "aff_a": 0, "aff_b": 0, "riv_a": 10, "riv_b": 10,
				"result": "As duas falam ao mesmo tempo. Quando o eco termina, nenhuma se lembra da primeira vez que se conheceram."
			}
		]
	}
]


func get_character(char_id: String) -> Dictionary:
	return CHARACTERS.get(char_id, {})


func get_gift(gift_id: String) -> Dictionary:
	return GIFTS.get(gift_id, {})


func get_affection_rank(val: int) -> String:
	if val >= 80:
		return "Pacto Íntimo (Romance)"
	if val >= 50:
		return "Confidente"
	if val >= 20:
		return "Amizade"
	return "Distante"


func get_rivalry_rank(val: int) -> String:
	if val >= 75:
		return "Ruptura Sombria"
	if val >= 45:
		return "Rivalidade"
	if val >= 20:
		return "Atrito"
	return "Neutro"


func get_pair_bond_label(val: int) -> String:
	if val >= 70:
		return "Vínculo Profundo (+)"
	if val >= 30:
		return "Harmonia (+)"
	if val <= -30:
		return "Inimizade (-)"
	return "Neutro"


func get_dialogue_for(char_id: String, affection: int, rivalry: int, cycle: int) -> Dictionary:
	var hostile := rivalry >= 50 and rivalry > affection
	match char_id:
		"kaelen":
			if hostile:
				return {
					"mood": "angry",
					"prompt": "Kaelen limpa a lâmina sem erguer os olhos quando você se aproxima.\n\n\"Mais ordens do Vigia? Diga logo para onde devo apontar a espada antes que a chama apague.\"",
					"choices": [
						{"label": "\"Não vim dar ordens. Só queria saber se você aguenta mais uma descida.\"", "aff": 8, "riv": -6, "mood": "surprised", "reply": "Ele pausa por um segundo. \"Eu aguento. Só não espere gratidão.\""},
						{"label": "\"Preciso da sua fúria intacta lá embaixo, Kaelen.\"", "aff": 2, "riv": 10, "mood": "determined", "reply": "\"Então estamos entendidos. Eu corto, você ancora. Nada além disso.\""},
						{"label": "\"Se quebrar na Espiral, eu mesmo corto sua âncora.\"", "aff": -4, "riv": 14, "mood": "angry", "reply": "Um sorriso seco corta seu rosto. \"Honesto. Quase admiro isso.\""}
					]
				}
			if affection >= 50:
				return {
					"mood": "happy",
					"prompt": "Kaelen está encostado perto do farol, observando as cinzas caírem no mar negro.\n\n\"Quando você ancora minha mente lá dentro... o barulho dos mortos diminui. É estranho confiar em alguém de novo.\"",
					"choices": [
						{"label": "\"Enquanto eu segurar a âncora, você nunca vai enfrentar o escuro sozinho.\"", "aff": 14, "riv": 0, "mood": "happy", "reply": "Ele toca seu ombro brevemente, o olhar suavizado pela primeira vez. \"Se o farol cair, que seja conosco lado a lado.\""},
						{"label": "\"Seu passado não define o que estamos salvando agora.\"", "aff": 10, "riv": 0, "mood": "determined", "reply": "\"Talvez você tenha razão, Vigia. Vamos garantir que amanhã exista.\""},
						{"label": "\"Não confie demais em mim. A Espiral cobra tudo no fim.\"", "aff": 0, "riv": 10, "mood": "sad", "reply": "Kaelen fecha a expressão novamente. \"Entendido. Voltarei a manter distância.\""}
					]
				}
			return {
				"mood": "neutral",
				"prompt": "Kaelen observa o portão da Espiral em silêncio, a capa manchada de fuligem.\n\n\"A Maré Zero não perdoa hesitação. Como anda o pulso da cidade hoje, Vigia?\"",
				"choices": [
					{"label": "\"Firme. E quero você descansado antes da próxima incursão.\"", "aff": 10, "riv": 0, "mood": "happy", "reply": "\"Agradeço a preocupação, embora descanso raramente venha sem pesadelos.\""},
					{"label": "\"As pessoas têm medo, mas confiam na sua lâmina.\"", "aff": 7, "riv": 2, "mood": "determined", "reply": "\"Confiança é pesada demais. Prefiro que temam o abismo.\""},
					{"label": "\"Pouco importa como estão. Só me interessa sua eficiência em combate.\"", "aff": -2, "riv": 12, "mood": "angry", "reply": "Ele aperta o punho da espada. \"Frio como um bom carrasco. Ótimo.\""}
				]
			}

		"sera":
			if hostile:
				return {
					"mood": "angry",
					"prompt": "Sera gira um fragmento sombrio entre os dedos, seus olhos carmesins brilhando no escuro.\n\n\"Ah, o Vigia que teme o próprio poder. Veio vigiar meus livros de novo?\"",
					"choices": [
						{"label": "\"Vim tentar entender o preço que você está pagando pelo Véu.\"", "aff": 9, "riv": -5, "mood": "surprised", "reply": "\"Curioso... poucos perguntam o preço antes de exigir o milagre.\""},
						{"label": "\"Use qualquer magia proibida que quiser, contanto que mate os monstros.\"", "aff": 2, "riv": 10, "mood": "determined", "reply": "\"Ora, ora... talvez você tenha mais escuridão aí dentro do que admite.\""},
						{"label": "\"Mantenha sua heresia sob controle ou vai apodrecer na cela.\"", "aff": -4, "riv": 14, "mood": "angry", "reply": "Ela ri baixo. \"Tente trancar o Véu, Vigia. Vai descobrir quem manda na jaula.\""}
					]
				}
			if affection >= 50:
				return {
					"mood": "sad",
					"prompt": "Entre velas pálidas, Sera fecha o grimório assim que escuta seus passos.\n\n\"Se eu perder minha última memória no fundo da Espiral... você se lembraria de quem eu fui antes do Véu?\"",
					"choices": [
						{"label": "\"Eu guardarei cada pedaço da sua história comigo, Sera. Prometo.\"", "aff": 14, "riv": 0, "mood": "happy", "reply": "Sera segura sua mão com dedos frios e sinceros. \"Então mesmo a escuridão eterna vale o risco.\""},
						{"label": "\"Não vamos deixar chegar a esse ponto. Voltaremos inteiros.\"", "aff": 10, "riv": 0, "mood": "happy", "reply": "Ela sorri com doçura melancólica. \"Você é teimoso demais para um mundo morto.\""},
						{"label": "\"Memórias são peso morto na batalha. Foque no poder.\"", "aff": -2, "riv": 12, "mood": "sad", "reply": "\"Frio como sempre... não sei por que esperei outra resposta.\""}
					]
				}
			return {
				"mood": "neutral",
				"prompt": "Sera traça runas violetas no ar úmido da Cidade-Farol.\n\n\"A chama de Kurogane mal ilumina três ruas. Não acha fascinante o quanto a humanidade se agarra a uma faísca?\"",
				"choices": [
					{"label": "\"É essa faísca que ainda nos torna humanos, Sera.\"", "aff": 10, "riv": 0, "mood": "happy", "reply": "\"Poético... e perigoso. Mas confesso que gosto de ouvir você falar assim.\""},
					{"label": "\"Ensine-me sobre essas runas. Quero entender o Véu.\"", "aff": 8, "riv": 2, "mood": "determined", "reply": "\"Cuidado com o que deseja aprender. O Véu sempre olha de volta.\""},
					{"label": "\"Pare de perder tempo com filosofia e prepare o baralho.\"", "aff": -2, "riv": 11, "mood": "angry", "reply": "Os olhos dela cintilam com irritação contida. \"Como desejar, mestre.\""}
				]
			}

		"rinne":
			if hostile:
				return {
					"mood": "angry",
					"prompt": "Rinne ajusta a fita escarlate no pulso, mantendo postura rígida de guarda.\n\n\"Se veio me mandar ignorar o colapso do esquadrão outra vez, economize fôlego.\"",
					"choices": [
						{"label": "\"Você estava certa da última vez. Quero ouvir sua estratégia hoje.\"", "aff": 10, "riv": -6, "mood": "happy", "reply": "Ela relaxa os ombros um pouco. \"Obrigada. Precisamos proteger as mentes antes que quebrem.\""},
						{"label": "\"Seu dever é obedecer à âncora, não questionar minhas escolhas.\"", "aff": -4, "riv": 14, "mood": "angry", "reply": "\"Eu protejo os vivos, Vigia. Não as suas ambições.\""},
						{"label": "\"Então prove que sua proteção basta quando o Arauto surgir.\"", "aff": 2, "riv": 10, "mood": "determined", "reply": "\"Não vou recuar um passo. Pode apostar nisso.\""}
					]
				}
			if affection >= 50:
				return {
					"mood": "happy",
					"prompt": "No alto da muralha, Rinne divide um pouco de chá quente enquanto o vento sopra sobre o mar.\n\n\"Quando olho para você ancorando o grupo... sinto que ainda há algo além da sobrevivência esperando por nós.\"",
					"choices": [
						{"label": "\"Quando fecharmos a Espiral, quero ver um amanhecer real ao seu lado.\"", "aff": 15, "riv": 0, "mood": "surprised", "reply": "O rosto dela cora sob a luz do farol. \"Vou segurar o escudo firme até esse dia chegar.\""},
						{"label": "\"Você é o coração de Kurogane, Rinne. Obrigado por não desistir.\"", "aff": 10, "riv": 0, "mood": "happy", "reply": "\"E você é quem nos impede de afundar. Seguimos juntos.\""},
						{"label": "\"Não faça promessas num lugar condenado.\"", "aff": -2, "riv": 10, "mood": "sad", "reply": "Ela abaixa a xícara devagar. \"Entendi. Perdão pela fraqueza.\""}
					]
				}
			return {
				"mood": "neutral",
				"prompt": "Rinne patrulha a praça com armadura limpa apesar da fuligem constante.\n\n\"O turno da noite foi calmo, mas o eco da Fenda está mais alto. Como está sua mente antes da próxima partida?\"",
				"choices": [
					{"label": "\"Mais tranquilo sabendo que você cobre nossa retaguarda.\"", "aff": 10, "riv": 0, "mood": "happy", "reply": "Um sorriso breve ilumina seu rosto. \"Nunca vou deixar o escuro tocar quem eu jurei proteger.\""},
					{"label": "\"Precisamos treinar mais defesa e controle de estresse.\"", "aff": 7, "riv": 2, "mood": "determined", "reply": "\"Concordo. Uma mente firme vale tanto quanto uma espada afiada.\""},
					{"label": "\"Esqueça minha mente. Só foque em bloquear os golpes.\"", "aff": -3, "riv": 11, "mood": "sad", "reply": "\"...Certo. Serei apenas o seu escudo, então.\""}
				]
			}

		"vex":
			if hostile:
				return {
					"mood": "angry",
					"prompt": "Vex aparece sentada no telhado baixo e salta bem na sua frente com um sorriso afiado.\n\n\"E aí, chefia tirana~ Veio cortar minhas asas ou fazer mais uma aposta suja?\"",
					"choices": [
						{"label": "\"Vim propor uma trégua justa. Quero você do meu lado de verdade.\"", "aff": 9, "riv": -6, "mood": "surprised", "reply": "Ela inclina a cabeça, surpresa. \"Ooh~ agora sim ficou interessante! Vou pensar no caso.\""},
						{"label": "\"Aposte sua vida se quiser, contanto que derrube os alvos.\"", "aff": 2, "riv": 10, "mood": "determined", "reply": "\"Hehe! Agora você fala minha língua, Vigia sombrio!\""},
						{"label": "\"Se trair a formação lá dentro, eu te deixo na Espiral.\"", "aff": -4, "riv": 14, "mood": "angry", "reply": "O sorriso dela não vacila nem um milímetro. \"Tenta a sorte, querido~\""}
					]
				}
			if affection >= 50:
				return {
					"mood": "neutral",
					"prompt": "Vex encosta as costas na sua silenciosamente no beco iluminado por lanternas, sem a máscara de piadas por um instante.\n\n\"Sabe... você é a única pessoa em Kurogane que não olha pra mim como se eu fosse quebrar ou trair alguém.\"",
					"choices": [
						{"label": "\"Porque eu sei que seu sorriso é armadura, Vex. Aqui você pode baixar a guarda.\"", "aff": 15, "riv": 0, "mood": "surprised", "reply": "Ela segura sua manga com força inesperada e sorri baixinho. \"Traidor... fez meu coração bater rápido.\""},
						{"label": "\"Somos dois sobreviventes no mesmo barco afundando. Eu confio em você.\"", "aff": 10, "riv": 0, "mood": "happy", "reply": "\"Então vamos roubar o melhor final possível desse fim de mundo!\""},
						{"label": "\"Não fique mole agora. Prefiro você imprevisível.\"", "aff": 0, "riv": 10, "mood": "sad", "reply": "Ela dá uma risadinha seca e recua para as sombras. \"Como quiser, chefe~\""}
					]
				}
			return {
				"mood": "neutral",
				"prompt": "Vex gira uma adaga roxa entre os nós dos dedos ao pé da torre do farol.\n\n\"Entediado na cidade, Vigia? Posso te ensinar três truques ilegais antes de descermos pro pesadelo!\"",
				"choices": [
					{"label": "\"Me mostra, mas sem veneno na minha xícara dessa vez.\"", "aff": 10, "riv": 0, "mood": "happy", "reply": "\"Haha! Prometo nada, mas você tem ótimo humor pro fim do mundo!\""},
					{"label": "\"Se os truques ajudarem contra os Elites, eu aceito.\"", "aff": 7, "riv": 3, "mood": "determined", "reply": "\"Prático e direto. Gosto de parceiros assim!\""},
					{"label": "\"Guarde essas brincadeiras infantis. Foco na missão.\"", "aff": -2, "riv": 11, "mood": "angry", "reply": "Ela faz uma careta teatral. \"Credo, tão sério quanto o Kaelen.\""}
				]
			}
	return {}


func get_gift_reaction(char_id: String, gift_id: String) -> Dictionary:
	var reaction := _gift_effect(char_id, gift_id)
	match char_id:
		"rinne":
			match gift_id:
				"fita_escarlate":
					reaction.mood = "surprised"
					reaction.text = "Rinne prende a respiração. «Onde você achou isso? Minha irmã fazia esse mesmo nó. Posso guardar a fita?»"
				"cha_ervas":
					reaction.mood = "happy"
					reaction.text = "«Você lembrou.» Rinne abre espaço no banco da muralha. «Ainda está quente. Senta aqui um pouco.»"
				"dado_viciado":
					reaction.mood = "angry"
					reaction.text = "Rinne devolve o dado. «Os guardas confiam em mim. O que eu faria com um dado desses?»"
				_:
					reaction.mood = "neutral"
					reaction.text = "«Obrigada por lembrar de mim, Vigia.»"
		"kaelen":
			match gift_id:
				"pedra_amolar":
					reaction.mood = "surprised"
					reaction.text = "Kaelen passa o polegar pela pedra gasta. «Esta marca... é da antiga guarda. Onde encontrou isto, Vigia?»"
				"cafe_preto":
					reaction.mood = "happy"
					reaction.text = "«Sem açúcar. Exatamente como nas rondas.» Os ombros de Kaelen relaxam por um instante quase imperceptível."
				"lirio_cinzento":
					reaction.mood = "angry"
					reaction.text = "Kaelen recua a mão antes de tocar a flor pálida. «Não me traga lembranças de sepulturas. Já carrego mortos suficientes.»"
				_:
					reaction.mood = "neutral"
					reaction.text = "«Aceito sua oferta, Vigia. Será útil antes da descida.»"
		"sera":
			match gift_id:
				"grimorio_lacrado":
					reaction.mood = "surprised"
					reaction.text = "Sera aproxima os dedos do selo antigo com fascínio contido. «Um tratado intacto dos arquivos proibidos... Como conseguiu abrir caminho até ele?»"
				"vinho_carmim":
					reaction.mood = "happy"
					reaction.text = "«Um brinde antes da maré?» Sera ergue a taça com um sorriso discreto e enigmático. «Ao menos não beberemos sozinhos esta noite.»"
				"selos_ordem":
					reaction.mood = "angry"
					reaction.text = "Os olhos carmesins de Sera ficam gélidos. «Os papéis de quem me baniu? Queime isso longe dos meus olhos.»"
				_:
					reaction.mood = "neutral"
					reaction.text = "«Agradeço o gesto, Vigia. Poucos se lembram de quem caminha no Véu.»"
		"vex":
			match gift_id:
				"dado_viciado":
					reaction.mood = "surprised"
					reaction.text = "Vex arregala os olhos e pega o dado no ar. «Espera... o peso desse osso está perfeito! Onde você roubou uma relíquia dessas?!»"
				"doce_amargo":
					reaction.mood = "happy"
					reaction.text = "«Aha! Doce de cinzas do porto!» Vex abre um sorriso travesso. «Você sabe mesmo como subornar uma ladra, chefia~»"
				"diario_vigilia":
					reaction.mood = "angry"
					reaction.text = "O sorriso de Vex desaparece na hora. «Regras, culpas e lições de moral? Fica com esse sermão pra você.»"
				_:
					reaction.mood = "neutral"
					reaction.text = "«Olha só, um mimo pro meu bolso~ Valeu, Vigia!»"
	return reaction


func _gift_effect(char_id: String, gift_id: String) -> Dictionary:
	var c := get_character(char_id)
	var likes: Array = c.get("likes", [])
	var hates: Array = c.get("hates", [])
	if likes.has(gift_id):
		return {
			"tier": "loved",
			"aff": 15,
			"riv": -5,
			"text": "%s segura o presente com expressão genuinamente tocada. (+15 Afeição)" % c["short"]
		}
	if hates.has(gift_id):
		return {
			"tier": "hated",
			"aff": -5,
			"riv": 12,
			"text": "%s franze o cenho ao ver o presente e o afasta devagar. (+12 Inimizade)" % c["short"]
		}
	return {
		"tier": "neutral",
		"aff": 6,
		"riv": 0,
		"text": "%s agradece o gesto com um aceno discreto. (+6 Afeição)" % c["short"]
	}


func get_date_scene_for(char_id: String, affection: int, _rivalry: int) -> Dictionary:
	var intimate := affection >= 45
	match char_id:
		"kaelen":
			return {
				"title": "Encontro Noturno — Terraço do Farol com Kaelen",
				"mood": "happy" if intimate else "neutral",
				"prompt": ("Kaelen divide uma garrafa escura com você no ponto mais alto da muralha, longe das patrulhas. O vento move seu cachecol carmesim.\n\n\"Aqui em cima quase dá para esquecer a Espiral... Se sobrevivermos ao próximo eclipse, Vigia, não quero mais lutar apenas por dever. Quero ficar por você.\"" if intimate else "Na mesa reservada da Taverna das Cinzas, Kaelen deixa a espada encostada e observa a vela entre vocês.\n\n\"Faz anos que não sento para beber sem esperar uma emboscada. Por que me chamou esta noite, Vigia?\""),
				"choices": [
					{"label": "Segurar a mão dele: \"Porque ao seu lado até esta cidade condenada parece um lar.\"", "aff": 20, "riv": -4, "mood": "happy", "reply": "Kaelen entrelaça os dedos nos seus com firmeza silenciosa. Sua lâmina brilhará por você na próxima incursão."},
					{"label": "Brindar juntos: \"Para lembrarmos pelo que vale a pena voltar vivos amanhã.\"", "aff": 15, "riv": 0, "mood": "happy", "reply": "Um raro sorriso sincero surge no rosto de Kaelen. \"À nossa vigília, então.\""},
					{"label": "Provocar o orgulho dele: \"Quero saber até onde sua fúria chega quando luta só por mim.\"", "aff": 4, "riv": 16, "mood": "determined", "reply": "Os olhos prateados dele faiscam. \"Você verá na próxima fenda, Vigia.\""}
				]
			}
		"sera":
			return {
				"title": "Encontro Noturno — Jardim do Véu com Sera",
				"mood": "happy" if intimate else "neutral",
				"prompt": ("Sob flores noturnas luminescentes, Sera retira o véu negro, deixando os cabelos prateados tocarem seus ombros.\n\n\"Nenhum ritual nos meus grimórios explica o que sinto quando você ancora minha alma. Fique perto de mim esta noite... antes que a névoa reclame o resto.\"" if intimate else "Em um canto à meia-luz da Taverna das Cinzas, Sera serve duas taças carmesins.\n\n\"Um convite particular do nosso Vigia? Cuidado... as pessoas vão achar que você se rendeu à bruxa da cidade.\""),
				"choices": [
					{"label": "Aproximar-se sem medo: \"Se for feitiço seu, Sera, não quero ser curado.\"", "aff": 20, "riv": -4, "mood": "surprised", "reply": "Sera cora levemente e apoia a testa no seu ombro. \"Então nosso pacto está selado.\""},
					{"label": "Conversar até a madrugada sobre o mundo antes da Maré Zero.", "aff": 15, "riv": 0, "mood": "happy", "reply": "Os olhos carmesins de Sera suavizam com memórias quentes há muito esquecidas."},
					{"label": "Desafiar o Véu: \"Mostre seu poder proibido sem reservas na próxima descida.\"", "aff": 4, "riv": 16, "mood": "determined", "reply": "Sera ergue a taça com um sorriso perigoso. \"Prepare-se para segurar minha âncora.\""}
				]
			}
		"rinne":
			return {
				"title": "Encontro Noturno — Mirante das Cinzas com Rinne",
				"mood": "happy" if intimate else "surprised",
				"prompt": ("Rinne caminha ao seu lado pelo cais iluminado pelas lanternas, sem a armadura pesada de guarda.\n\n\"Sempre achei que meu único papel fosse ser o escudo de Kurogane... mas quando estou com você, quero viver como alguém que pode amar de verdade.\"" if intimate else "Na Taverna das Cinzas, Rinne aquece as mãos numa caneca fumegante, visivelmente sem jeito fora de serviço.\n\n\"Eu... não costumo sair de folga. Mas fiquei muito feliz quando você me convidou, Vigia.\""),
				"choices": [
					{"label": "Tocar a fita escarlate com carinho: \"Prometo proteger o seu coração assim como você protege a todos.\"", "aff": 20, "riv": -4, "mood": "happy", "reply": "Rinne sorri emocionada e segura sua mão junto ao peito. Seu escudo será inabalável amanhã."},
					{"label": "Agradecer por toda noite em que ela manteve a cidade de pé.", "aff": 15, "riv": 0, "mood": "happy", "reply": "\"Enquanto você estiver comigo, nunca vou fraquejar.\""},
					{"label": "Exigir perfeição: \"Não baixe a guarda nem aqui. O Abismo nos espera.\"", "aff": -2, "riv": 16, "mood": "determined", "reply": "O sorriso dela desaparece, dando lugar a uma determinação fria e implacável."}
				]
			}

		"vex":
			return {
				"title": "Encontro Noturno — Telhados de Kurogane com Vex",
				"mood": "happy" if intimate else "determined",
				"prompt": ("Sentada na beira do telhado sob o farol azul, Vex deixa as adagas de lado e encosta a cabeça no seu ombro.\n\n\"Sem apostas hoje, Vigia... Só fica aqui comigo mais um pouquinho. Você é o único prêmio que eu realmente tenho medo de perder.\"" if intimate else "Vex reserva a mesa mais escura da Taverna das Cinzas com um sorriso travesso.\n\n\"Olha só~ O Vigia me chamando pra sair! Veio tentar decifrar meus segredos ou perdeu uma aposta?\""),
				"choices": [
					{"label": "Sorrir de volta: \"Vim porque não existe ninguém em Kurogane que me fascine mais que você.\"", "aff": 20, "riv": -4, "mood": "surprised", "reply": "Pela primeira vez Vex fica sem resposta, o rosto corado sob a luz neon-violeta. \"...Golpe baixo, Vigia~\""},
					{"label": "Dividir doces amargos e rir das histórias absurdas da cidade.", "aff": 15, "riv": 0, "mood": "happy", "reply": "A risada genuína de Vex afasta o peso sombrio da noite."},
					{"label": "Propor uma aposta letal para a próxima incursão na Espiral.", "aff": 5, "riv": 16, "mood": "determined", "reply": "\"Hehe! Fechado! Vou fatiar tudo que aparecer pela frente!\""}
				]
			}
	return {}
