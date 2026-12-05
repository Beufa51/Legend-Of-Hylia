class_name Decors
# CATALOGUE des décors qu'on achète chez Romane et Valentine (boutique.gd) et qu'on place dans la MAISON ACHETÉE du village ouest (decoration.gd).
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
	"banc":         {"nom": "Petit banc",       "image": "v_banc_cosy",            "emprise": Vector2i(2, 1), "bloque": true,  "prix": 15, "max": 2, "texte": "Un banc de bois pour deux."},
	"table_ronde":  {"nom": "Table ronde",      "image": "v_table_ronde",     "emprise": Vector2i(2, 2), "bloque": true,  "prix": 25, "max": 2, "texte": "La table des repas de famille."},
	"coffre":       {"nom": "Coffre",           "image": "v_coffre",          "emprise": Vector2i(2, 2), "bloque": true,  "prix": 35, "max": 1, "texte": "Un beau coffre ferré, solide et bien fermé."},
	"mannequin":    {"nom": "Mannequin d'armure", "image": "v_mannequin",     "emprise": Vector2i(1, 1), "bloque": true,  "prix": 45, "max": 1, "texte": "Comme à la caserne. Tu t'y crois déjà !"},
	"etagere":      {"nom": "Étagère",          "image": "v_etagere",         "emprise": Vector2i(3, 1), "bloque": true,  "prix": 40, "max": 1, "texte": "Des livres, des pots, des souvenirs."},
	"table":        {"nom": "Table en bois",     "image": "v_table_cosy",           "emprise": Vector2i(3, 2), "bloque": true,  "prix": 50, "max": 1, "texte": "Assez grande pour inviter tout le village."},
	"armoire":      {"nom": "Armoire",          "image": "v_armoire_cosy",         "emprise": Vector2i(2, 1), "bloque": true,  "prix": 60, "max": 1, "texte": "Une grande armoire de chêne."},
	"ratelier":     {"nom": "Râtelier de lances", "image": "v_ratelier_lances", "emprise": Vector2i(4, 1), "bloque": true, "prix": 70, "max": 1, "texte": "Le rêve de toute recrue de la Garde."},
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
	"etagere_graines": {"nom": "Étagère à graines", "image": "v_etagere_graines", "emprise": Vector2i(2, 1), "bloque": true, "prix": 45, "max": 1, "texte": "Chaque petit sachet a son dessin."},
	"etagere_bocaux": {"nom": "Étagère à bocaux", "image": "v_etagere_bocaux", "emprise": Vector2i(3, 1), "bloque": true, "prix": 50, "max": 1, "texte": "Confitures, épices et trésors de grand-mère."},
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
	"vitrine": {"nom": "Vitrine en verre", "image": "v_vitrine", "emprise": Vector2i(2, 1), "bloque": true, "prix": 80, "max": 1, "texte": "Pour exposer tes plus belles médailles."},
	# DÉCORS DU JARDIN (posés dans la PROPRIÉTÉ, rangés dans la BROUETTE ; images : Outils/traiter_clotures.py). « lot » = pièces livrées par achat.
	"cloture_bois": {"nom": "Clôture de bois (x5)", "image": "v_cloture_h", "emprise": Vector2i(1, 1), "bloque": true, "prix": 10, "max": 80, "lot": 5, "lieu": "jardin", "texte": "5 morceaux de clôture. Pose-les côte à côte : ils se raccordent tout seuls."},
	"haie": {"nom": "Haie taillée (x5)", "image": "v_haie_m", "emprise": Vector2i(1, 1), "bloque": true, "prix": 15, "max": 80, "lot": 5, "lieu": "jardin", "texte": "5 morceaux de haie bien taillée, pour border le jardin."},
	"portillon": {"nom": "Portillon", "image": "v_portillon", "emprise": Vector2i(1, 1), "bloque": false, "prix": 12, "max": 4, "lieu": "jardin", "texte": "Une petite porte dans ta clôture : elle s'ouvre toute seule devant toi."},
	"massif_fleurs": {"nom": "Massif de fleurs", "image": "v_massif_fleurs", "emprise": Vector2i(3, 1), "bloque": true, "prix": 20, "max": 6, "lieu": "jardin", "texte": "Un massif fleuri, déjà planté. Les papillons vont adorer."},
	# SALON COSY (images : Outils/traiter_salon_cosy.py) et FENÊTRES (Outils/traiter_papiers_fenetres.py)
	"canape": {"nom": "Canapé crème", "image": "v_canape", "emprise": Vector2i(4, 2), "bloque": true, "prix": 85, "max": 2, "texte": "Moelleux comme un nuage. On s'y assoit... en pensée."},
	"fauteuil_osier": {"nom": "Fauteuil en osier", "image": "v_fauteuil_osier", "emprise": Vector2i(2, 2), "bloque": true, "prix": 40, "max": 4, "texte": "Un coussin crème dans un panier d'osier. Le coin lecture rêvé."},
	"fauteuil_osier_g": {"nom": "Fauteuil en osier (de biais)", "image": "v_fauteuil_osier_g", "emprise": Vector2i(2, 2), "bloque": true, "prix": 40, "max": 4, "texte": "Le même, tourné vers le salon. Retourne-le (R) pour qu'il regarde de l'autre côté."},
	"table_basse": {"nom": "Table basse", "image": "v_table_basse", "emprise": Vector2i(3, 2), "bloque": true, "prix": 45, "max": 2, "texte": "Un livre ouvert, un thé, une bougie : pose-y ce que tu veux."},
	"bibliotheque": {"nom": "Bibliothèque", "image": "v_bibliotheque", "emprise": Vector2i(3, 1), "bloque": true, "prix": 75, "max": 2, "texte": "Des livres jusqu'au plafond. Personne ne les a tous lus."},
	"poele": {"nom": "Poêle à bois", "image": "v_poele", "emprise": Vector2i(2, 1), "bloque": true, "prix": 120, "max": 1, "texte": "Une flamme qui danse derrière la vitre. La pièce la plus chaleureuse du royaume."},
	"lampadaire": {"nom": "Lampadaire", "image": "v_lampadaire", "emprise": Vector2i(1, 1), "bloque": true, "prix": 35, "max": 3, "texte": "Un abat-jour doré : le soir, il baigne tout le coin d'une lumière douce."},
	"lampe_gueridon": {"nom": "Lampe sur guéridon", "image": "v_lampe_gueridon", "emprise": Vector2i(1, 1), "bloque": true, "prix": 28, "max": 3, "texte": "Une petite lampe sur un pied de bois, à côté du fauteuil."},
	"horloge_comtoise": {"nom": "Horloge comtoise", "image": "v_horloge_comtoise", "emprise": Vector2i(1, 1), "bloque": true, "prix": 70, "max": 1, "texte": "Elle est plus grande que toi. Son balancier berce la maison."},
	"portemanteau": {"nom": "Portemanteau", "image": "v_portemanteau", "emprise": Vector2i(1, 1), "bloque": true, "prix": 30, "max": 2, "texte": "Un chapeau de paille y attend déjà. Le tien aussi, peut-être."},
	"commode_telephone": {"nom": "Commode et téléphone", "image": "v_commode_telephone", "emprise": Vector2i(2, 1), "bloque": true, "prix": 55, "max": 2, "texte": "Un vieux téléphone à cadran. Il ne sonne jamais, mais il est joli."},
	"globe": {"nom": "Globe terrestre", "image": "v_globe", "emprise": Vector2i(1, 1), "bloque": true, "prix": 40, "max": 1, "texte": "Tout le royaume tient dedans. Cocorico y est à peine un point."},
	"tableau_fleurs": {"nom": "Tableau : le bouquet", "image": "v_tableau_fleurs", "emprise": Vector2i(2, 2), "bloque": false, "prix": 30, "max": 3, "texte": "Un bouquet peint dans un cadre doré. Il ne fane jamais."},
	"applique": {"nom": "Applique murale", "image": "v_applique", "emprise": Vector2i(1, 1), "bloque": false, "prix": 20, "max": 6, "texte": "Une petite lampe au mur : parfaite pour éclairer un coin sombre."},
	"tapis_grand": {"nom": "Grand tapis d'Orient", "image": "v_tapis_grand", "emprise": Vector2i(6, 3), "bloque": false, "prix": 90, "max": 1, "texte": "Un tapis rouge aux motifs fins. Il rend n'importe quelle pièce accueillante."},
	"tapis_moyen": {"nom": "Tapis d'Orient", "image": "v_tapis_moyen", "emprise": Vector2i(5, 2), "bloque": false, "prix": 55, "max": 2, "texte": "Un tapis allongé, idéal devant le canapé."},
	"tapis_petit": {"nom": "Petit tapis d'entrée", "image": "v_tapis_petit", "emprise": Vector2i(3, 1), "bloque": false, "prix": 22, "max": 3, "texte": "Pour s'essuyer les bottes en rentrant."},
	"fenetre_nue": {"nom": "Fenêtre simple", "image": "v_fenetre_nue", "emprise": Vector2i(2, 2), "bloque": false, "prix": 25, "max": 4, "texte": "Un peu de ciel dans la pièce. Elle ne se pose qu'en haut du mur."},
	"fenetre_rideaux_rouges": {"nom": "Fenêtre à rideaux rouges", "image": "v_fenetre_rideaux_rouges", "emprise": Vector2i(2, 2), "bloque": false, "prix": 40, "max": 4, "texte": "De beaux rideaux de velours rouge. Très chic, très chaud."},
	"fenetre_rideaux_creme": {"nom": "Fenêtre à rideaux crème", "image": "v_fenetre_rideaux_creme", "emprise": Vector2i(2, 2), "bloque": false, "prix": 35, "max": 4, "texte": "Des rideaux de lin crème qui filtrent le soleil."},
	"fenetre_volets": {"nom": "Fenêtre à volets verts", "image": "v_fenetre_volets", "emprise": Vector2i(2, 2), "bloque": false, "prix": 35, "max": 4, "texte": "Des volets de bois vert, comme à la campagne."},
	"fenetre_ronde": {"nom": "Petite fenêtre ronde", "image": "v_fenetre_ronde", "emprise": Vector2i(2, 2), "bloque": false, "prix": 30, "max": 4, "texte": "Un hublot de bois blanc. Original !"},
	"fenetre_baie": {"nom": "Grande baie vitrée", "image": "v_fenetre_baie", "emprise": Vector2i(2, 2), "bloque": false, "prix": 60, "max": 3, "texte": "Plein de petits carreaux : la lumière entre à flots."},
	"lit_bleu":     {"nom": "Lit d'ami",        "image": "v_lit_cosy",        "emprise": Vector2i(2, 3), "bloque": true,  "prix": 80, "max": 1, "texte": "Un lit bien fait. Frappe-le de ton épée pour dormir : tes cœurs reviennent, la partie est sauvée et le jardin boit pendant la nuit."},
	"pk_chevet": {"nom": "Table de chevet", "image": "v_pk_chevet", "emprise": Vector2i(1, 1), "bloque": true, "prix": 18, "max": 4, "texte": "Un tiroir pour les secrets, un dessus pour la bougie."},
	"pk_buffet": {"nom": "Buffet de bois", "image": "v_pk_buffet", "emprise": Vector2i(2, 1), "bloque": true, "prix": 45, "max": 2, "texte": "Un buffet bien rempli, qui sent la cire d'abeille."},
	"pk_armoire_brune": {"nom": "Armoire brune", "image": "v_pk_armoire_brune", "emprise": Vector2i(1, 1), "bloque": true, "prix": 40, "max": 2, "texte": "Haute et étroite : le coin parfait pour une cape de garde."},
	"pk_commode": {"nom": "Commode à tiroirs", "image": "v_pk_commode", "emprise": Vector2i(2, 1), "bloque": true, "prix": 40, "max": 3, "texte": "Trois tiroirs qui coulissent doucement."},
	"pk_colonne": {"nom": "Haute armoire", "image": "v_pk_colonne", "emprise": Vector2i(1, 1), "bloque": true, "prix": 45, "max": 2, "texte": "Elle touche presque le plafond."},
	"pk_table_longue": {"nom": "Table de ferme", "image": "v_pk_table_longue", "emprise": Vector2i(3, 2), "bloque": true, "prix": 55, "max": 2, "texte": "Assez longue pour toute la famille et les voisins."},
	"pk_etagere_basse": {"nom": "Petite bibliothèque", "image": "v_pk_etagere_basse", "emprise": Vector2i(2, 1), "bloque": true, "prix": 38, "max": 3, "texte": "Des livres à portée de main."},
	"pk_bibliotheque_haute": {"nom": "Grande bibliothèque claire", "image": "v_pk_bibliotheque_haute", "emprise": Vector2i(3, 1), "bloque": true, "prix": 70, "max": 2, "texte": "Des centaines d'histoires, rangées par couleur."},
	"pk_bibliotheque_pleine": {"nom": "Bibliothèque de chêne", "image": "v_pk_bibliotheque_pleine", "emprise": Vector2i(3, 1), "bloque": true, "prix": 85, "max": 2, "texte": "Sombre et savante : on y trouve même un tiroir à cartes."},
	"pk_banc_pouf": {"nom": "Pouf de bois", "image": "v_pk_banc_pouf", "emprise": Vector2i(2, 1), "bloque": true, "prix": 16, "max": 3, "texte": "Pour poser les pieds, ou le thé."},
	"pk_chaise_bois": {"nom": "Chaise de bois", "image": "v_pk_chaise_bois", "emprise": Vector2i(1, 1), "bloque": true, "prix": 10, "max": 6, "texte": "Simple et solide."},
	"pk_chaise_blanche": {"nom": "Chaise blanche", "image": "v_pk_chaise_blanche", "emprise": Vector2i(1, 1), "bloque": true, "prix": 12, "max": 6, "texte": "Fraîche et claire, pour la cuisine."},
	"pk_table_ronde_pied": {"nom": "Guéridon", "image": "v_pk_table_ronde_pied", "emprise": Vector2i(1, 1), "bloque": true, "prix": 18, "max": 3, "texte": "Une petite table sur un pied, pour la lampe ou la plante."},
	"pk_horloge": {"nom": "Horloge de parquet", "image": "v_pk_horloge", "emprise": Vector2i(1, 1), "bloque": true, "prix": 80, "max": 1, "texte": "Elle sonne les heures. Presque."},
	"pk_lampadaire": {"nom": "Lampadaire à abat-jour", "image": "v_pk_lampadaire", "emprise": Vector2i(1, 1), "bloque": true, "prix": 35, "max": 3, "texte": "Un abat-jour crème, éteint."},
	"pk_lampadaire_allume": {"nom": "Lampadaire allumé", "image": "v_pk_lampadaire_v", "emprise": Vector2i(1, 1), "bloque": true, "prix": 40, "max": 3, "texte": "Une lumière douce pour les soirées."},
	"pk_lampe_table": {"nom": "Lampe de table", "image": "v_pk_lampe_table", "emprise": Vector2i(1, 1), "bloque": true, "prix": 22, "max": 4, "texte": "Un petit cercle de lumière chaude."},
	"pk_miroir": {"nom": "Miroir sur pied", "image": "v_pk_miroir", "emprise": Vector2i(2, 1), "bloque": true, "prix": 50, "max": 1, "texte": "Pour vérifier que le casque est bien droit."},
	"pk_poele": {"nom": "Poêle à bois", "image": "v_pk_poele", "emprise": Vector2i(2, 1), "bloque": true, "prix": 45, "max": 1, "texte": "Éteint pour l'instant."},
	"pk_poele_feu": {"nom": "Poêle allumé", "image": "v_pk_poele_v", "emprise": Vector2i(2, 1), "bloque": true, "prix": 60, "max": 1, "texte": "Le feu crépite : la pièce se réchauffe."},
	"pk_canape": {"nom": "Canapé orange", "image": "v_pk_canape", "emprise": Vector2i(3, 2), "bloque": true, "prix": 75, "max": 2, "texte": "Mou, profond, plein de coussins."},
	"pk_canape_vert": {"nom": "Canapé vert mousse", "image": "v_pk_canape_v", "emprise": Vector2i(3, 2), "bloque": true, "prix": 75, "max": 2, "texte": "Un vert doux de sous-bois."},
	"pk_canape_petit": {"nom": "Banquette", "image": "v_pk_canape_petit", "emprise": Vector2i(3, 1), "bloque": true, "prix": 50, "max": 2, "texte": "Pour deux, ou un chat."},
	"pk_fauteuil": {"nom": "Fauteuil orange", "image": "v_pk_fauteuil", "emprise": Vector2i(2, 2), "bloque": true, "prix": 45, "max": 4, "texte": "Le fauteuil de Papa, version rembourrée."},
	"pk_fauteuil_vert": {"nom": "Fauteuil vert", "image": "v_pk_fauteuil_v", "emprise": Vector2i(2, 2), "bloque": true, "prix": 45, "max": 4, "texte": "On s'y enfonce avec un livre."},
	"pk_fauteuil_rond": {"nom": "Fauteuil rond", "image": "v_pk_fauteuil_rond", "emprise": Vector2i(2, 2), "bloque": true, "prix": 45, "max": 4, "texte": "Parfait pour une sieste."},
	"pk_fauteuil_rond_vert": {"nom": "Fauteuil rond vert", "image": "v_pk_fauteuil_rond_v", "emprise": Vector2i(2, 2), "bloque": true, "prix": 45, "max": 4, "texte": "Un vert apaisant."},
	"pk_plante": {"nom": "Plante en pot", "image": "v_pk_plante", "emprise": Vector2i(1, 1), "bloque": true, "prix": 12, "max": 6, "texte": "Elle pousse toute seule, ou presque."},
	"pk_lit": {"nom": "Lit douillet", "image": "v_pk_lit_v", "emprise": Vector2i(2, 3), "bloque": true, "prix": 90, "max": 2, "texte": "Draps verts et oreiller moelleux. Frappe-le de ton épée pour dormir."},
	"pk_frigo": {"nom": "Réfrigérateur", "image": "v_pk_frigo", "emprise": Vector2i(2, 1), "bloque": true, "prix": 90, "max": 1, "texte": "Un petit mot sur la porte : « Pense au lait. »"},
	"pk_cuisiniere": {"nom": "Cuisinière", "image": "v_pk_cuisiniere", "emprise": Vector2i(2, 1), "bloque": true, "prix": 80, "max": 1, "texte": "Quatre feux et un four : la soupe de Maman."},
	"pk_plan_travail": {"nom": "Plan de travail", "image": "v_pk_plan_travail", "emprise": Vector2i(5, 1), "bloque": true, "prix": 100, "max": 1, "texte": "Évier, tiroirs, placards : toute une cuisine."},
	"pk_coussin_chien": {"nom": "Panier de chien", "image": "v_pk_coussin_chien", "emprise": Vector2i(2, 1), "bloque": false, "prix": 20, "max": 2, "texte": "Un coussin rond, au cas où un chien passerait."},
	"p16_lit_vert": {"nom": "Petit lit vert", "image": "v_p16_lit_vert", "emprise": Vector2i(2, 2), "bloque": true, "prix": 50, "max": 3, "texte": "Une couette vert olive. Frappe-le de ton épée pour dormir."},
	"p16_lit_bleu": {"nom": "Petit lit bleu", "image": "v_p16_lit_bleu", "emprise": Vector2i(2, 2), "bloque": true, "prix": 50, "max": 3, "texte": "Une couette bleue comme le ciel. Frappe-le de ton épée pour dormir."},
	"p16_table": {"nom": "Table de salon", "image": "v_p16_table", "emprise": Vector2i(2, 1), "bloque": true, "prix": 40, "max": 3, "texte": "Un plateau clair sur quatre pieds."},
	"p16_tabouret": {"nom": "Tabouret rond", "image": "v_p16_tabouret", "emprise": Vector2i(1, 1), "bloque": true, "prix": 8, "max": 6, "texte": "Rond et rembourré."},
	"p16_tabouret_bas": {"nom": "Pouf de bois", "image": "v_p16_tabouret_bas", "emprise": Vector2i(1, 1), "bloque": true, "prix": 8, "max": 6, "texte": "Bas, rond, solide."},
	"p16_chevet": {"nom": "Chevet de bois", "image": "v_p16_chevet", "emprise": Vector2i(1, 1), "bloque": true, "prix": 16, "max": 4, "texte": "Un petit tiroir à côté du lit."},
	"p16_livres": {"nom": "Pile de livres", "image": "v_p16_livres", "emprise": Vector2i(1, 1), "bloque": false, "prix": 6, "max": 6, "texte": "Rouge, jaune, bleu, vert : un dessus de table qui a l'air vécu."},
	"p16_plante": {"nom": "Plante verte", "image": "v_p16_plante", "emprise": Vector2i(1, 1), "bloque": true, "prix": 12, "max": 6, "texte": "De longues feuilles bien vertes."},
	"p16_lampe": {"nom": "Lampe de chevet", "image": "v_p16_lampe", "emprise": Vector2i(1, 1), "bloque": false, "prix": 14, "max": 4, "texte": "Un petit abat-jour qui éclaire juste ce qu'il faut."},
	"p16_canape": {"nom": "Canapé en cuir", "image": "v_p16_canape", "emprise": Vector2i(3, 2), "bloque": true, "prix": 70, "max": 2, "texte": "Cuir brun et coussin rose : on s'y enfonce."},
	"p16_petite_table": {"nom": "Petite table", "image": "v_p16_petite_table", "emprise": Vector2i(1, 1), "bloque": true, "prix": 12, "max": 4, "texte": "Pour poser une tasse."},
	"p16_chaise": {"nom": "Chaise de face", "image": "v_p16_chaise", "emprise": Vector2i(1, 1), "bloque": true, "prix": 14, "max": 6, "texte": "Un dossier à barreaux."},
	"p16_chaise_cote": {"nom": "Chaise de profil", "image": "v_p16_chaise_cote", "emprise": Vector2i(1, 1), "bloque": true, "prix": 14, "max": 6, "texte": "Elle regarde la fenêtre."},
	"p16_tapis_ovale_beige": {"nom": "Tapis ovale beige", "image": "v_p16_tapis_ovale_beige", "emprise": Vector2i(2, 1), "bloque": false, "prix": 14, "max": 3, "texte": "Doux et clair."},
	"p16_tapis_ovale_gris": {"nom": "Tapis ovale gris-bleu", "image": "v_p16_tapis_ovale_gris", "emprise": Vector2i(2, 1), "bloque": false, "prix": 14, "max": 3, "texte": "Gris-bleu, comme un matin d'hiver."},
	"p16_tapis_or": {"nom": "Tapis doré", "image": "v_p16_tapis_or", "emprise": Vector2i(2, 1), "bloque": false, "prix": 18, "max": 3, "texte": "Une bordure sombre autour d'un cœur doré."},
	"p16_tapis_vert": {"nom": "Tapis vert d'eau", "image": "v_p16_tapis_vert", "emprise": Vector2i(2, 2), "bloque": false, "prix": 22, "max": 3, "texte": "Deux tons de vert, très reposants."},
	"p16_fenetre": {"nom": "Petite fenêtre", "image": "v_p16_fenetre", "emprise": Vector2i(1, 1), "bloque": false, "prix": 20, "max": 4, "texte": "Quatre carreaux et un rebord."},
	"pk_tapis_grand": {"nom": "Tapis brun à losanges", "image": "v_pk_tapis_grand", "emprise": Vector2i(3, 2), "bloque": false, "prix": 40, "max": 2, "texte": "Un grand tapis qui réchauffe la pièce."},
	"pk_tapis_grand_vert": {"nom": "Tapis vert doré", "image": "v_pk_tapis_grand_v", "emprise": Vector2i(3, 2), "bloque": false, "prix": 40, "max": 2, "texte": "Un tapis sobre et élégant."},
	"pk_tapis_losanges": {"nom": "Tapis long brun", "image": "v_pk_tapis_losanges", "emprise": Vector2i(2, 3), "bloque": false, "prix": 38, "max": 2, "texte": "Un tapis à motifs géométriques."},
	"pk_tapis_losanges_vert": {"nom": "Tapis long doré", "image": "v_pk_tapis_losanges_v", "emprise": Vector2i(2, 3), "bloque": false, "prix": 38, "max": 2, "texte": "Doré comme les blés."},
	"pk_tapis_ovale": {"nom": "Tapis ovale rouge", "image": "v_pk_tapis_ovale", "emprise": Vector2i(2, 1), "bloque": false, "prix": 16, "max": 3, "texte": "Petit, rond, rouge : tout de suite plus cosy."},
	"pk_tapis_ovale_vert": {"nom": "Tapis ovale vert", "image": "v_pk_tapis_ovale_v", "emprise": Vector2i(2, 1), "bloque": false, "prix": 16, "max": 3, "texte": "Un petit rond de mousse."},
	"pk_tapis_runner": {"nom": "Tapis de couloir", "image": "v_pk_tapis_runner_h", "emprise": Vector2i(2, 1), "bloque": false, "prix": 20, "max": 3, "texte": "Un tapis rayé tout en laine."},
	"pk_tapis_runner_vert": {"nom": "Tapis de couloir multicolore", "image": "v_pk_tapis_runner_h_v", "emprise": Vector2i(2, 1), "bloque": false, "prix": 20, "max": 3, "texte": "Rayures de toutes les couleurs."},
}

# DÉCORS MURAUX : accrochés au mur du haut (jamais posés au sol, on ne marche pas dessus).
const FENETRES := ["fenetre_nue", "fenetre_rideaux_rouges", "fenetre_rideaux_creme", "fenetre_volets", "fenetre_ronde", "fenetre_baie", "p16_fenetre"]   # se posent seulement en haut du mur
const MURAUX := ["fenetre_nue", "fenetre_rideaux_rouges", "fenetre_rideaux_creme", "fenetre_volets", "fenetre_ronde", "fenetre_baie", "tableau_fleurs", "applique", "banniere", "tableau_colline", "tableau_coq", "tableau_fruits", "etagere_murale", "lanterne_murale", "enseigne", "horloge", "carte",
	"bouclier_coq", "epees_croisees", "rosette", "rubans_mur", "fougere_suspendue", "p16_fenetre"]
const PLANTES := ["pot_fleurs", "cactus", "jacinthe", "vase_fleurs", "tournesol_seau", "herbes", "ficus", "bonsai", "fougere_suspendue", "pk_plante", "p16_plante"]
const TAPIS := ["tapis_rouge", "tapis_rond", "tapis_bleu", "peau_ours", "tapis_grand", "tapis_moyen", "tapis_petit", "pk_coussin_chien", "pk_tapis_grand", "pk_tapis_grand_vert", "pk_tapis_losanges", "pk_tapis_losanges_vert", "pk_tapis_ovale", "pk_tapis_ovale_vert", "pk_tapis_runner", "pk_tapis_runner_vert", "p16_tapis_ovale_beige", "p16_tapis_ovale_gris", "p16_tapis_or", "p16_tapis_vert"]
# PETITS OBJETS : on peut les poser SUR une table (un vase de fleurs sur la table ronde, une lanterne sur le comptoir...) ou par terre.
const PETITS := ["pot", "pot_fleurs", "cactus", "jacinthe", "vase_fleurs", "tournesol_seau", "herbes", "bonsai", "lanterne_table", "panier_oeufs", "seau", "pk_lampe_table", "p16_livres", "p16_lampe"]
# SURFACES : les meubles qui portent des petits objets : hauteur (en pixels du jeu) dont l'objet est « soulevé » sur le plateau, et rangées utilisables.
const SURFACES := {
	"table_ronde": {"lift": 11, "rangees": "toutes"}, "table": {"lift": 13, "rangees": "avant"}, "comptoir": {"lift": 11, "rangees": "toutes"},
	"etal_fruits": {"lift": 16, "rangees": "avant"}, "coffre": {"lift": 12, "rangees": "avant"}, "table_basse": {"lift": 9, "rangees": "avant"},
	"commode_telephone": {"lift": 12, "rangees": "avant"},
	"pk_table_longue": {"lift": 12, "rangees": "avant"}, "pk_table_ronde_pied": {"lift": 12, "rangees": "toutes"}, "pk_commode": {"lift": 13, "rangees": "avant"}, "pk_chevet": {"lift": 12, "rangees": "toutes"}, "pk_buffet": {"lift": 13, "rangees": "avant"},
	"p16_table": {"lift": 12, "rangees": "toutes"}, "p16_petite_table": {"lift": 10, "rangees": "toutes"}, "p16_chevet": {"lift": 10, "rangees": "toutes"}}   # « avant » : seule la rangée du devant porte des objets
# THÈMES (séries de meubles assortis) : une pièce cohérente est mieux notée (voir la note de la maison).
const THEMES := {
	"rustique": {"nom": "Rustique", "ids": ["pot", "seau", "chaise", "tonneau", "caisse", "banc", "table_ronde", "table", "coffre", "etagere", "armoire", "tonneau_pommes", "caisse_legumes", "panier_oeufs", "herbes", "tournesol_seau", "enseigne", "etagere_murale", "etagere_bocaux"]},
	"cosy": {"nom": "Cosy", "ids": ["tapis_rouge", "tapis_rond", "tapis_bleu", "peau_ours", "lanterne_table", "lanterne_murale", "pot_fleurs", "vase_fleurs", "jacinthe", "ficus", "bonsai", "fougere_suspendue", "cactus", "tableau_colline", "tableau_fruits", "horloge", "lit_bleu",
		"canape", "fauteuil_osier", "fauteuil_osier_g", "table_basse", "bibliotheque", "poele", "lampadaire", "lampe_gueridon", "horloge_comtoise", "portemanteau", "commode_telephone", "globe", "tableau_fleurs", "applique", "tapis_grand", "tapis_moyen", "tapis_petit",
		"fenetre_rideaux_rouges", "fenetre_rideaux_creme", "fenetre_baie"] + ["p16_lit_vert", "p16_lit_bleu", "p16_table", "p16_tabouret", "p16_tabouret_bas", "p16_chevet", "p16_livres", "p16_plante", "p16_lampe", "p16_canape", "p16_petite_table", "p16_chaise", "p16_chaise_cote", "p16_tapis_ovale_beige", "p16_tapis_ovale_gris", "p16_tapis_or", "p16_tapis_vert", "p16_fenetre"] + ["pk_chevet", "pk_buffet", "pk_armoire_brune", "pk_commode", "pk_colonne", "pk_table_longue", "pk_etagere_basse", "pk_bibliotheque_haute", "pk_bibliotheque_pleine", "pk_banc_pouf", "pk_chaise_bois", "pk_chaise_blanche", "pk_table_ronde_pied", "pk_horloge", "pk_lampadaire", "pk_lampadaire_allume", "pk_lampe_table", "pk_miroir", "pk_poele", "pk_poele_feu", "pk_canape", "pk_canape_vert", "pk_canape_petit", "pk_fauteuil", "pk_fauteuil_vert", "pk_fauteuil_rond", "pk_fauteuil_rond_vert", "pk_plante", "pk_lit", "pk_frigo", "pk_cuisiniere", "pk_plan_travail", "pk_coussin_chien", "pk_tapis_grand", "pk_tapis_grand_vert", "pk_tapis_losanges", "pk_tapis_losanges_vert", "pk_tapis_ovale", "pk_tapis_ovale_vert", "pk_tapis_runner", "pk_tapis_runner_vert"]},
	"garde": {"nom": "Garde royale", "ids": ["banniere", "tableau_coq", "bouclier_coq", "epees_croisees", "rosette", "rubans_mur", "ratelier", "mannequin", "carte", "vitrine"]},
	"commerce": {"nom": "Petit commerce", "ids": ["balance_marchand", "presentoir", "etagere_graines", "etal_fruits", "comptoir", "sac_grains", "foin"]},
}
const ACTIFS := ["lit_bleu", "pk_lit", "p16_lit_vert", "p16_lit_bleu"]   # réagissent au coup d'épée (voir interieur.gd::utiliser_decor)
const LUMINEUX := ["lanterne_murale", "lanterne_table", "lampadaire", "lampe_gueridon", "applique", "poele", "pk_lampadaire_allume", "pk_lampe_table", "pk_poele_feu", "p16_lampe"]   # une lueur chaude qui vacille
# Réglage de la lueur : [où est la source dans l'image (0 = haut, 1 = bas), rayon en px du jeu, intensité, vacille fort ?]
const LUEURS := {"lanterne_murale": [0.4, 20, 0.6, false], "lanterne_table": [0.4, 20, 0.6, false], "lampadaire": [0.18, 40, 0.5, false],
	"lampe_gueridon": [0.25, 28, 0.5, false], "applique": [0.3, 26, 0.45, false], "poele": [0.72, 42, 0.7, true],
	"pk_lampadaire_allume": [0.2, 42, 0.55, false], "pk_lampe_table": [0.25, 26, 0.5, false], "pk_poele_feu": [0.7, 44, 0.7, true], "p16_lampe": [0.3, 22, 0.5, false]}
const JARDIN := ["cloture_bois", "haie", "portillon", "massif_fleurs"]   # se posent dehors, dans la propriété
const RACCORDS := {"cloture_bois": "cloture", "portillon": "cloture", "haie": "haie"}   # morceaux qui se raccordent à leurs voisins de la même famille
const SERIES := ["cloture_bois", "haie"]   # en les posant, on reprend aussitôt le morceau suivant (on « trace » une clôture)
const MAX_BOUQUETS := 6   # bouquets cueillis au jardin (décor « vase_fleurs ») qu'on peut avoir en tout


# --- ORIENTATIONS : un meuble se tourne dans tous les sens ---------------------------------------------------------------------------
# Orientation r (0 à 3, sauvegardée dans la clé « r » de Etat.decors ; l'ancienne clé « m » = 1) : 0 = de face, 1 = côté droit, 2 = de dos, 3 = côté gauche.
#  - un TAPIS tourne vraiment (l'image pivote de 90°, son emprise se retourne) ;
#  - un meuble qui a des images de ses autres côtés (Assets/HD/v_<image>_r1.png, _r2, _r3) les utilise (de côté, son emprise se retourne aussi) ;
#  - sinon (pas encore d'autres vues) il ne fait que se retourner comme dans un miroir (2 orientations).
static var _vues_existantes := {}


static func _a_une_vue(image: String, r: int) -> bool:
	var cle := "%s_r%d" % [image, r]
	if not _vues_existantes.has(cle):
		_vues_existantes[cle] = Ecran.existe("res://Assets/HD/%s.png" % cle)
	return _vues_existantes[cle]


# L'orientation d'un décor (dictionnaire de Etat.decors), anciennes sauvegardes comprises.
static func rot(d: Dictionary) -> int:
	if d.has("r"):
		return posmod(int(d["r"]), 4)
	return 1 if d.get("m", false) else 0


# Comment s'affiche le décor `id` dans l'orientation `r` : image, retourné (miroir) ?, rotation (degrés), emprise.
static func vue(id: String, r: int) -> Dictionary:
	var def: Dictionary = CATALOGUE[id]
	var e: Vector2i = def["emprise"]
	r = posmod(r, 4)
	var tourne := Vector2i(e.y, e.x)
	if id in TAPIS:
		return {"image": def["image"], "flip": false, "rot": 90.0 * r, "emprise": tourne if r % 2 == 1 else e}
	if r > 0 and _a_une_vue(def["image"], r):
		return {"image": "%s_r%d" % [def["image"], r], "flip": false, "rot": 0.0, "emprise": tourne if r % 2 == 1 else e}
	return {"image": def["image"], "flip": r % 2 == 1, "rot": 0.0, "emprise": e}


static func emprise_de(d: Dictionary) -> Vector2i:
	return vue(d["id"], rot(d))["emprise"]


# Les orientations possibles du décor `id` (0 toujours ; pour un meuble sans autre vue : 0 et 1 = miroir).
static func orientations(id: String) -> Array:
	if id in TAPIS:
		return [0, 1, 2, 3]
	var liste := [0]
	for r in range(1, 4):
		if _a_une_vue(CATALOGUE[id]["image"], r):
			liste.append(r)
	if liste.size() == 1:
		liste.append(1)
	return liste


# L'orientation d'après (sens = 1) ou d'avant (sens = -1).
static func orientation_suivante(id: String, r: int, sens: int) -> int:
	var liste := orientations(id)
	var i := liste.find(r)
	if i < 0:
		i = 0
	return liste[posmod(i + sens, liste.size())]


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
	"table", "etal_fruits", "armoire", "comptoir", "ratelier", "lit_bleu", "vitrine", "cloture_bois", "portillon", "haie", "massif_fleurs", "applique", "fenetre_nue", "tapis_petit", "lampe_gueridon", "portemanteau", "lampadaire", "fenetre_ronde", "fenetre_rideaux_creme", "tableau_fleurs", "fenetre_volets", "fauteuil_osier", "fauteuil_osier_g", "globe", "fenetre_rideaux_rouges", "table_basse", "tapis_moyen", "commode_telephone", "fenetre_baie", "horloge_comtoise", "bibliotheque", "canape", "tapis_grand", "poele", "pk_chaise_bois", "pk_chaise_blanche", "pk_plante", "pk_banc_pouf", "pk_tapis_ovale", "pk_tapis_ovale_vert", "pk_chevet", "pk_table_ronde_pied", "pk_coussin_chien", "pk_tapis_runner", "pk_tapis_runner_vert", "pk_lampe_table", "pk_lampadaire", "pk_etagere_basse", "pk_tapis_losanges", "pk_tapis_losanges_vert", "pk_armoire_brune", "pk_commode", "pk_lampadaire_allume", "pk_tapis_grand", "pk_tapis_grand_vert", "pk_buffet", "pk_colonne", "pk_poele", "pk_fauteuil", "pk_fauteuil_vert", "pk_fauteuil_rond", "pk_fauteuil_rond_vert", "pk_miroir", "pk_canape_petit", "pk_table_longue", "pk_poele_feu", "pk_bibliotheque_haute", "pk_canape", "pk_canape_vert", "pk_horloge", "pk_cuisiniere", "pk_bibliotheque_pleine", "pk_lit", "pk_frigo", "pk_plan_travail", "p16_lit_vert", "p16_lit_bleu", "p16_table", "p16_tabouret", "p16_tabouret_bas", "p16_chevet", "p16_livres", "p16_plante", "p16_lampe", "p16_canape", "p16_petite_table", "p16_chaise", "p16_chaise_cote", "p16_tapis_ovale_beige", "p16_tapis_ovale_gris", "p16_tapis_or", "p16_tapis_vert", "p16_fenetre"]

# PAPIERS PEINTS (maison achetée) : nom, prix (le crème est offert). Images : Assets/HD/v_papier_<n>.png (mur du haut), v_papier_cote_<n>.png (murs de côté), v_papier_icone_<n>.png (catalogue).
const PAPIERS := [
	{"nom": "Crème", "prix": 0, "texte": "Un fond clair et chaleureux : il met tous les meubles en valeur."},
	{"nom": "Bleu ciel", "prix": 25, "texte": "Un bleu doux, comme un matin d'été."},
	{"nom": "Vert sauge", "prix": 25, "texte": "Un vert tendre et reposant, comme un coin de jardin."},
	{"nom": "Rose poudré", "prix": 25, "texte": "Un rose délicat pour une pièce toute douce."},
	{"nom": "Rayures", "prix": 35, "texte": "De fines rayures sombres sur fond crème. Très élégant."},
	{"nom": "Petites roses", "prix": 45, "texte": "Un semis de petites roses : le charme d'une maison de campagne."},
	{"nom": "Losanges", "prix": 40, "texte": "Un motif de losanges gris, sobre et moderne."},
	{"nom": "Étoiles", "prix": 40, "texte": "De petites étoiles sur le mur. Idéal pour une chambre de futur garde."},
]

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
const CADEAU_MAISON := ["tapis_petit", "lampe_gueridon", "fauteuil_osier"]   # offerts dans la malle à la première visite


# Combien d'exemplaires de ce décor le joueur possède (placés ou dans la malle).
static func nombre(id: String) -> int:
	var n := 0
	for d in Etat.decors:
		if d["id"] == id:
			n += 1
	return n


# Les meubles de Maman, la première fois qu'on entre dans la maison.
static func preparer() -> void:
	if not Etat.est("decors_init"):
		for d in DEPART:
			Etat.decors.append({"id": d[0], "x": d[1], "y": d[2]})
		Etat.noter("decors_init")   # (sauvegarde aussi les décors)
	if not Etat.est("fenetres_init"):   # la maison a deux fenêtres à rideaux crème au départ : on ne décore jamais un mur aveugle
		for x in [6, 16]:
			Etat.decors.append({"id": "fenetre_rideaux_creme", "x": x, "y": 2})
		Etat.noter("fenetres_init")
	if not Etat.est("cadeau_maison"):   # un petit cadeau de bienvenue dans la malle : de quoi commencer à meubler tout de suite
		for id in CADEAU_MAISON:
			Etat.decors.append({"id": id, "x": -1, "y": -1})
		Etat.noter("cadeau_maison")
