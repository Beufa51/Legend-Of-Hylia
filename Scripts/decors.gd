class_name Decors
# CATALOGUE des décors qu'on achète chez Rosine (boutique.gd) et qu'on place dans la MAISON ACHETÉE du village ouest (decoration.gd).
# Les décors possédés sont dans Etat.decors : [{ "id": "chaise", "x": 9, "y": 9 }, ...] ; x = -1 : rangé dans la malle.
# Les cases (x, y) sont celles de l'écran InterieurMaisonOuest (25 x 14 cases).

# id -> nom affiché, image (Assets/Gemini/tuiles/), emprise en cases, bloque le passage ?, prix en rubis, nombre maximum, petite description
const CATALOGUE := {
	"pot":          {"nom": "Pot de terre",     "image": "v_pot",             "emprise": Vector2i(1, 1), "bloque": true,  "prix": 5,  "max": 4, "texte": "Un pot tout simple. On a envie de le casser... mais non !"},
	"pot_fleurs":   {"nom": "Pot de fleurs",    "image": "v_pot_fleurs",      "emprise": Vector2i(1, 1), "bloque": true,  "prix": 12, "max": 4, "texte": "Des fleurs du jardin d'Anselme. Ça sent bon !"},
	"seau":         {"nom": "Seau",             "image": "v_seau",            "emprise": Vector2i(1, 1), "bloque": true,  "prix": 6,  "max": 2, "texte": "Un seau d'eau du puits."},
	"chaise":       {"nom": "Chaise",           "image": "v_chaise",          "emprise": Vector2i(1, 1), "bloque": true,  "prix": 8,  "max": 4, "texte": "Pour s'asseoir après une longue épreuve."},
	"tonneau":      {"nom": "Tonneau",          "image": "v_tonneau",         "emprise": Vector2i(1, 1), "bloque": true,  "prix": 10, "max": 3, "texte": "Plein de pommes de la ferme."},
	"caisse":       {"nom": "Caisse",           "image": "v_caisse2",         "emprise": Vector2i(1, 1), "bloque": true,  "prix": 8,  "max": 3, "texte": "Une caisse de bois solide."},
	"foin":         {"nom": "Botte de foin",    "image": "v_foin",            "emprise": Vector2i(1, 1), "bloque": true,  "prix": 7,  "max": 2, "texte": "Les poules adorent. Toi un peu moins."},
	"tapis_rouge":  {"nom": "Tapis rouge",      "image": "v_tapis_rouge",     "emprise": Vector2i(3, 2), "bloque": false, "prix": 20, "max": 2, "texte": "Un tapis doux. On peut poser des meubles dessus."},
	"tapis_rond":   {"nom": "Grand tapis rond", "image": "v_tapis_rond",      "emprise": Vector2i(3, 3), "bloque": false, "prix": 30, "max": 1, "texte": "Le tapis des grandes maisons du royaume."},
	"banniere":     {"nom": "Bannière du coq",  "image": "v_banniere",        "emprise": Vector2i(1, 2), "bloque": false, "prix": 30, "max": 2, "texte": "Le coq doré du village, fier sur son drap rouge."},
	"banc":         {"nom": "Petit banc",       "image": "v_banc",            "emprise": Vector2i(2, 1), "bloque": true,  "prix": 15, "max": 2, "texte": "Un banc de bois pour deux."},
	"table_ronde":  {"nom": "Table ronde",      "image": "v_table_ronde",     "emprise": Vector2i(2, 2), "bloque": true,  "prix": 25, "max": 2, "texte": "La table des repas de famille."},
	"coffre":       {"nom": "Coffre",           "image": "v_coffre",          "emprise": Vector2i(2, 2), "bloque": true,  "prix": 35, "max": 1, "texte": "Un beau coffre ferré, solide et bien fermé."},
	"mannequin":    {"nom": "Mannequin d'armure", "image": "v_mannequin",     "emprise": Vector2i(1, 2), "bloque": true,  "prix": 45, "max": 1, "texte": "Comme à la caserne. Tu t'y crois déjà !"},
	"etagere":      {"nom": "Étagère",          "image": "v_etagere",         "emprise": Vector2i(3, 2), "bloque": true,  "prix": 40, "max": 1, "texte": "Des livres, des pots, des souvenirs."},
	"table":        {"nom": "Grande table",     "image": "v_table",           "emprise": Vector2i(4, 2), "bloque": true,  "prix": 50, "max": 1, "texte": "Assez grande pour inviter tout le village."},
	"armoire":      {"nom": "Armoire",          "image": "v_armoire",         "emprise": Vector2i(2, 3), "bloque": true,  "prix": 60, "max": 1, "texte": "Une grande armoire de chêne."},
	"ratelier":     {"nom": "Râtelier de lances", "image": "v_ratelier_lances", "emprise": Vector2i(4, 2), "bloque": true, "prix": 70, "max": 1, "texte": "Le rêve de toute recrue de la Garde."},
	"cactus": {"nom": "Petit cactus", "image": "v_cactus", "emprise": Vector2i(1, 1), "bloque": true, "prix": 8, "max": 4, "texte": "Il pique, mais il fleurit !"},
	"jacinthe": {"nom": "Jacinthes", "image": "v_jacinthe", "emprise": Vector2i(1, 2), "bloque": true, "prix": 12, "max": 4, "texte": "Elles sentent merveilleusement bon."},
	"vase_fleurs": {"nom": "Bouquet sauvage", "image": "v_vase_fleurs", "emprise": Vector2i(1, 2), "bloque": true, "prix": 14, "max": 3, "texte": "Cueilli ce matin, avec amour."},
	"tournesol_seau": {"nom": "Tournesol en seau", "image": "v_tournesol_seau", "emprise": Vector2i(1, 2), "bloque": true, "prix": 14, "max": 3, "texte": "Il regarde la fenêtre. Il attend le soleil."},
	"herbes": {"nom": "Bac d'herbes", "image": "v_herbes", "emprise": Vector2i(2, 1), "bloque": true, "prix": 16, "max": 3, "texte": "Du romarin, du thym et de la menthe."},
	"ficus": {"nom": "Ficus", "image": "v_ficus", "emprise": Vector2i(1, 2), "bloque": true, "prix": 22, "max": 2, "texte": "Un grand ficus. Il aime la lumière, comme toi."},
	"bonsai": {"nom": "Bonsaï", "image": "v_bonsai", "emprise": Vector2i(1, 2), "bloque": true, "prix": 40, "max": 2, "texte": "Un petit arbre patient, comme un bon garde."},
	"fougere_suspendue": {"nom": "Fougère suspendue", "image": "v_fougere_suspendue", "emprise": Vector2i(1, 2), "bloque": false, "prix": 18, "max": 2, "texte": "Elle pend du plafond. Très chic."},
	"lanterne_table": {"nom": "Lanterne de table", "image": "v_lanterne_table", "emprise": Vector2i(1, 2), "bloque": true, "prix": 12, "max": 3, "texte": "Une lueur douce pour les longues soirées."},
	"tonneau_pommes": {"nom": "Tonneau de pommes", "image": "v_tonneau_pommes", "emprise": Vector2i(1, 2), "bloque": true, "prix": 14, "max": 2, "texte": "Des pommes bien rouges. Miam."},
	"caisse_legumes": {"nom": "Caisse de légumes", "image": "v_caisse_legumes", "emprise": Vector2i(2, 1), "bloque": true, "prix": 12, "max": 2, "texte": "Navets, patates... de quoi faire une soupe."},
	"sac_grains": {"nom": "Sac de grains", "image": "v_sac_grains", "emprise": Vector2i(1, 1), "bloque": true, "prix": 8, "max": 3, "texte": "Il est lourd, mais il est à toi."},
	"panier_oeufs": {"nom": "Panier d'oeufs", "image": "v_panier_oeufs", "emprise": Vector2i(1, 1), "bloque": true, "prix": 10, "max": 3, "texte": "Les poules du village sont généreuses."},
	"balance_marchand": {"nom": "Balance de marchand", "image": "v_balance_marchand", "emprise": Vector2i(2, 2), "bloque": true, "prix": 30, "max": 1, "texte": "Pour peser tes rubis. Ou tes poules."},
	"presentoir": {"nom": "Présentoir à miniatures", "image": "v_presentoir", "emprise": Vector2i(2, 2), "bloque": true, "prix": 40, "max": 1, "texte": "De tout petits meubles, très mignons."},
	"etagere_graines": {"nom": "Étagère à graines", "image": "v_etagere_graines", "emprise": Vector2i(2, 2), "bloque": true, "prix": 45, "max": 1, "texte": "Chaque petit sachet a son dessin."},
	"etagere_bocaux": {"nom": "Étagère à bocaux", "image": "v_etagere_bocaux", "emprise": Vector2i(3, 2), "bloque": true, "prix": 50, "max": 1, "texte": "Confitures, épices et trésors de grand-mère."},
	"etal_fruits": {"nom": "Étal de fruits", "image": "v_etal_fruits", "emprise": Vector2i(3, 3), "bloque": true, "prix": 55, "max": 1, "texte": "Un petit marché rien que pour toi."},
	"comptoir": {"nom": "Comptoir de boutique", "image": "v_comptoir", "emprise": Vector2i(4, 2), "bloque": true, "prix": 60, "max": 1, "texte": "Tu peux jouer à la marchande."},
	"tapis_bleu": {"nom": "Tapis bleu", "image": "v_tapis_bleu", "emprise": Vector2i(2, 3), "bloque": false, "prix": 25, "max": 2, "texte": "Des losanges dorés sur fond bleu."},
	"peau_ours": {"nom": "Peau d'ours", "image": "v_peau_ours", "emprise": Vector2i(3, 3), "bloque": false, "prix": 45, "max": 1, "texte": "Elle a l'air féroce. Elle est très douce."},
	"tableau_colline": {"nom": "Tableau : les collines", "image": "v_tableau_colline", "emprise": Vector2i(2, 1), "bloque": false, "prix": 20, "max": 3, "texte": "Le village vu du haut de la colline."},
	"tableau_coq": {"nom": "Tableau : le coq", "image": "v_tableau_coq", "emprise": Vector2i(2, 2), "bloque": false, "prix": 30, "max": 2, "texte": "Le coq héraldique en grand portrait."},
	"tableau_fruits": {"nom": "Tableau : nature morte", "image": "v_tableau_fruits", "emprise": Vector2i(2, 1), "bloque": false, "prix": 25, "max": 2, "texte": "Des fruits qui n'ont jamais pourri."},
	"etagere_murale": {"nom": "Étagère murale", "image": "v_etagere_murale", "emprise": Vector2i(2, 1), "bloque": false, "prix": 25, "max": 3, "texte": "Quelques livres et une chandelle."},
	"lanterne_murale": {"nom": "Lanterne murale", "image": "v_lanterne_murale", "emprise": Vector2i(1, 2), "bloque": false, "prix": 15, "max": 4, "texte": "Elle éclaire le mur à sa façon."},
	"enseigne": {"nom": "Enseigne de bois", "image": "v_enseigne", "emprise": Vector2i(2, 1), "bloque": false, "prix": 18, "max": 2, "texte": "Une enseigne vierge : à toi d'imaginer le nom."},
	"horloge": {"nom": "Horloge à balancier", "image": "v_horloge", "emprise": Vector2i(1, 2), "bloque": false, "prix": 45, "max": 1, "texte": "Tic-tac, tic-tac. Une maison avec une horloge, ça fait tout de suite sérieux."},
	"carte": {"nom": "Carte du royaume", "image": "v_carte", "emprise": Vector2i(3, 2), "bloque": false, "prix": 35, "max": 1, "texte": "Il y a même un dragon dans un coin."},
	"bouclier_coq": {"nom": "Bouclier au coq", "image": "v_bouclier_coq", "emprise": Vector2i(2, 2), "bloque": false, "prix": 35, "max": 2, "texte": "Le coq doré sur le fer sombre."},
	"epees_croisees": {"nom": "Épées croisées", "image": "v_epees_croisees", "emprise": Vector2i(2, 2), "bloque": false, "prix": 40, "max": 2, "texte": "Deux lames qui se saluent."},
	"rosette": {"nom": "Rosette de ruban", "image": "v_rosette", "emprise": Vector2i(1, 2), "bloque": false, "prix": 20, "max": 3, "texte": "Pour les grands jours de victoire."},
	"rubans_mur": {"nom": "Panneau des rubans", "image": "v_rubans_mur", "emprise": Vector2i(3, 2), "bloque": false, "prix": 45, "max": 1, "texte": "Bronze, argent, or : tes rubans de mini-jeux."},
	"vitrine": {"nom": "Vitrine en verre", "image": "v_vitrine", "emprise": Vector2i(2, 3), "bloque": true, "prix": 80, "max": 1, "texte": "Pour exposer tes plus belles médailles."},
	# DÉCORS DU JARDIN (posés dans la PROPRIÉTÉ, rangés dans la BROUETTE ; images : Outils/traiter_clotures.py). « lot » = pièces livrées par achat.
	"cloture_bois": {"nom": "Clôture de bois (x5)", "image": "v_cloture_h", "emprise": Vector2i(1, 1), "bloque": true, "prix": 10, "max": 80, "lot": 5, "lieu": "jardin", "texte": "5 morceaux de clôture. Pose-les côte à côte : ils se raccordent tout seuls."},
	"haie": {"nom": "Haie taillée (x5)", "image": "v_haie_m", "emprise": Vector2i(1, 1), "bloque": true, "prix": 15, "max": 80, "lot": 5, "lieu": "jardin", "texte": "5 morceaux de haie bien taillée, pour border le jardin."},
	"portillon": {"nom": "Portillon", "image": "v_portillon", "emprise": Vector2i(1, 1), "bloque": false, "prix": 12, "max": 4, "lieu": "jardin", "texte": "Une petite porte dans ta clôture : elle s'ouvre toute seule devant toi."},
	"massif_fleurs": {"nom": "Massif de fleurs", "image": "v_massif_fleurs", "emprise": Vector2i(3, 1), "bloque": true, "prix": 20, "max": 6, "lieu": "jardin", "texte": "Un massif fleuri, déjà planté. Les papillons vont adorer."},
	"lit_bleu":     {"nom": "Lit d'ami",        "image": "v_lit_bleu",        "emprise": Vector2i(2, 3), "bloque": true,  "prix": 80, "max": 1, "texte": "Un lit bien fait. Frappe-le de ton épée pour dormir : tes cœurs reviennent, la partie est sauvée et le jardin boit pendant la nuit."},
}

# DÉCORS MURAUX : accrochés au mur du haut (jamais posés au sol, on ne marche pas dessus).
const MURAUX := ["banniere", "tableau_colline", "tableau_coq", "tableau_fruits", "etagere_murale", "lanterne_murale", "enseigne", "horloge", "carte",
	"bouclier_coq", "epees_croisees", "rosette", "rubans_mur", "fougere_suspendue"]
const PLANTES := ["pot_fleurs", "cactus", "jacinthe", "vase_fleurs", "tournesol_seau", "herbes", "ficus", "bonsai", "fougere_suspendue"]
const TAPIS := ["tapis_rouge", "tapis_rond", "tapis_bleu", "peau_ours"]
# PETITS OBJETS : on peut les poser SUR une table (un vase de fleurs sur la table ronde, une lanterne sur le comptoir...) ou par terre.
const PETITS := ["pot", "pot_fleurs", "cactus", "jacinthe", "vase_fleurs", "tournesol_seau", "herbes", "bonsai", "lanterne_table", "panier_oeufs", "seau"]
# SURFACES : les meubles qui portent des petits objets : hauteur (en pixels du jeu) dont l'objet est « soulevé » sur le plateau, et rangées utilisables.
const SURFACES := {
	"table_ronde": {"lift": 11, "rangees": "toutes"}, "table": {"lift": 13, "rangees": "avant"}, "comptoir": {"lift": 11, "rangees": "toutes"},
	"etal_fruits": {"lift": 16, "rangees": "avant"}, "coffre": {"lift": 12, "rangees": "avant"}}   # « avant » : seule la rangée du devant porte des objets
# THÈMES (séries de meubles assortis) : une pièce cohérente est mieux notée (voir la note de la maison).
const THEMES := {
	"rustique": {"nom": "Rustique", "ids": ["pot", "seau", "chaise", "tonneau", "caisse", "banc", "table_ronde", "table", "coffre", "etagere", "armoire", "tonneau_pommes", "caisse_legumes", "panier_oeufs", "herbes", "tournesol_seau", "enseigne", "etagere_murale", "etagere_bocaux"]},
	"cosy": {"nom": "Cosy", "ids": ["tapis_rouge", "tapis_rond", "tapis_bleu", "peau_ours", "lanterne_table", "lanterne_murale", "pot_fleurs", "vase_fleurs", "jacinthe", "ficus", "bonsai", "fougere_suspendue", "cactus", "tableau_colline", "tableau_fruits", "horloge", "lit_bleu"]},
	"garde": {"nom": "Garde royale", "ids": ["banniere", "tableau_coq", "bouclier_coq", "epees_croisees", "rosette", "rubans_mur", "ratelier", "mannequin", "carte", "vitrine"]},
	"commerce": {"nom": "Petit commerce", "ids": ["balance_marchand", "presentoir", "etagere_graines", "etal_fruits", "comptoir", "sac_grains", "foin"]},
}
const ACTIFS := ["lit_bleu"]   # réagissent au coup d'épée (voir interieur.gd::utiliser_decor)
const LUMINEUX := ["lanterne_murale", "lanterne_table"]   # une petite lueur chaude qui vacille
const JARDIN := ["cloture_bois", "haie", "portillon", "massif_fleurs"]   # se posent dehors, dans la propriété
const RACCORDS := {"cloture_bois": "cloture", "portillon": "cloture", "haie": "haie"}   # morceaux qui se raccordent à leurs voisins de la même famille
const SERIES := ["cloture_bois", "haie"]   # en les posant, on reprend aussitôt le morceau suivant (on « trace » une clôture)
const MAX_BOUQUETS := 6   # bouquets cueillis au jardin (décor « vase_fleurs ») qu'on peut avoir en tout


static func est_petit(id: String) -> bool:
	return id in PETITS


# Le thème (série) d'un décor : « rustique », « cosy », « garde », « commerce » ou "" s'il n'en a pas.
static func theme(id: String) -> String:
	for t in THEMES:
		if id in THEMES[t]["ids"]:
			return t
	return ""


static func est_jardin(id: String) -> bool:
	return id in JARDIN


# Pièces livrées par achat (5 morceaux de clôture...).
static func lot(id: String) -> int:
	return int(CATALOGUE[id].get("lot", 1))


static func est_mural(id: String) -> bool:
	return id in MURAUX


# Rayon de la boutique : "plante", "mural", "tapis", "jardin" ou "meuble".
static func categorie(id: String) -> String:
	if id in JARDIN:
		return "jardin"
	if id in PLANTES:
		return "plante"
	if id in MURAUX:
		return "mural"
	if id in TAPIS:
		return "tapis"
	return "meuble"


# LA MAISON À VENDRE (village ouest, porte « À vendre ») : achetée une fois, vide, à meubler.
const PRIX_MAISON := 200
const DRAPEAU_MAISON := "maison_achetee"

# Ce qui n'est pas un meuble : on l'achète une seule fois, ça agrandit la maison (drapeau « maison_agrandie »).
const AGRANDIR := "agrandir"
const PRIX_AGRANDIR := 150
const DRAPEAU_AGRANDIE := "maison_agrandie"

# L'ordre des articles dans la boutique (du moins cher au plus cher). Les GRAINES du jardin sont ajoutées par boutique.gd (« graine:navet »...).
# (« Agrandir la maison » n'est plus en vente : la maison achetée est déjà grande.)
const ORDRE := ["pot", "cactus", "seau", "chaise", "panier_oeufs", "jacinthe", "caisse", "caisse_legumes", "pot_fleurs", "lanterne_table",
	"vase_fleurs", "tournesol_seau", "tonneau", "tonneau_pommes", "banc", "herbes", "rosette", "lanterne_murale", "fougere_suspendue", "enseigne", "tableau_colline",
	"tapis_rouge", "ficus", "tapis_bleu", "tableau_fruits", "etagere_murale", "table_ronde", "balance_marchand", "tapis_rond", "banniere", "tableau_coq", "bouclier_coq",
	"carte", "coffre", "epees_croisees", "bonsai", "etagere", "presentoir", "peau_ours", "horloge", "etagere_graines", "mannequin", "rubans_mur", "etagere_bocaux",
	"table", "etal_fruits", "armoire", "comptoir", "ratelier", "lit_bleu", "vitrine", "cloture_bois", "portillon", "haie", "massif_fleurs"]

# PEINTURE de la maison (menu de la malle) : couleur (teinte appliquée par shader en gardant les détails du bois) et force du mélange.
const COULEURS_MURS := [
	{"nom": "Bois naturel", "couleur": Color(1, 1, 1), "force": 0.0},
	{"nom": "Crème", "couleur": Color(0.97, 0.91, 0.74), "force": 0.85},
	{"nom": "Blanc chaux", "couleur": Color(0.96, 0.96, 0.94), "force": 0.9},
	{"nom": "Bleu ciel", "couleur": Color(0.55, 0.75, 0.92), "force": 0.85},
	{"nom": "Vert sauge", "couleur": Color(0.6, 0.76, 0.58), "force": 0.85},
	{"nom": "Rose poudré", "couleur": Color(0.93, 0.68, 0.72), "force": 0.85},
	{"nom": "Jaune miel", "couleur": Color(0.95, 0.78, 0.35), "force": 0.85},
	{"nom": "Lavande", "couleur": Color(0.7, 0.62, 0.88), "force": 0.85},
	{"nom": "Bordeaux", "couleur": Color(0.62, 0.2, 0.25), "force": 0.85},
	{"nom": "Gris ardoise", "couleur": Color(0.45, 0.5, 0.56), "force": 0.85},
]
const COULEURS_SOL := [
	{"nom": "Parquet naturel", "couleur": Color(1, 1, 1), "force": 0.0},
	{"nom": "Chêne clair", "couleur": Color(0.92, 0.76, 0.5), "force": 0.6},
	{"nom": "Noyer", "couleur": Color(0.5, 0.32, 0.2), "force": 0.7},
	{"nom": "Ébène", "couleur": Color(0.3, 0.24, 0.22), "force": 0.75},
	{"nom": "Pierre claire", "couleur": Color(0.78, 0.78, 0.74), "force": 0.85},
	{"nom": "Carreaux bleus", "couleur": Color(0.5, 0.65, 0.8), "force": 0.7},
	{"nom": "Terre cuite", "couleur": Color(0.78, 0.45, 0.32), "force": 0.75},
]

# La maison achetée est vide : plus de meubles de départ (ceux de Maman sont fixes dans la maison du héros).
const DEPART := []


# Combien d'exemplaires de ce décor le joueur possède (placés ou dans la malle).
static func nombre(id: String) -> int:
	var n := 0
	for d in Etat.decors:
		if d["id"] == id:
			n += 1
	return n


# Les meubles de Maman, la première fois qu'on entre dans la maison.
static func preparer() -> void:
	if Etat.est("decors_init"):
		return
	for d in DEPART:
		Etat.decors.append({"id": d[0], "x": d[1], "y": d[2]})
	Etat.noter("decors_init")   # (sauvegarde aussi les décors)
