# Liste des répliques (à corriger)

Corrige directement le texte après le `›` (ou dis-moi les changements). Chaque réplique = une bulle de dialogue. L'identifiant (ex. `V03-b2`) servira de nom de fichier pour la voix. Les `[condition]` indiquent quand la version est dite.


## Colette — Village ouest  (sprite Woman)

**Version 1 — [q_panier_rendu]**
- `V01-a1` › Mon linge sèche, et mon cœur est léger : merci ! Moi, je préfère les coqs de ma basse-cour.

**Version 2 — [q_panier_trouve]**  _(effet : q_panier_rendu,rubis:60,insigne_q_colette)_
- `V01-b1` › Mon panier de linge ! Et pas une chaussette de perdue !
- `V01-b2` › Tiens, tu l'as bien mérité : des rubis, et un insigne de ma collection.

**Version 3 — [q_panier_pris]**
- `V01-c1` › Mon panier a été emporté par le vent, vers l'est de l'allée de la Forteresse. Il y aurait une source cachée, derrière des ronces épaisses...

**Version 4 — [par défaut]**  _(effet : q_panier_pris)_
- `V01-d1` › Oh, tu es la nouvelle recrue ! Tout le village parle de ton épreuve.
- `V01-d2` › Dis-moi, le vent a emporté mon panier de linge jusque dans les bois, à l'est de l'allée de la Forteresse.
- `V01-d3` › Personne n'ose y aller. Tu pourrais le chercher ?

## Vieux Gaspard — Village ouest  (sprite OldMan)

**Version 1 — [fragment_gauche]**
- `V02-a1` › Une aile entière... Ton père n'a jamais dépassé la quatrième plume, tu sais.
- `V02-a2` › Lui, il garde le royaume à Cocorico, maintenant. Il serait fier de toi. Moi aussi, petit.

**Version 2 — [plume3]**
- `V02-b1` › Tu as réveillé le chant du coq, alors ?
- `V02-b2` › Les cloches ne mentent jamais : écoute bien avant de frapper.

**Version 3 — [par défaut]**
- `V02-c1` › Le coq chante chaque aube depuis mille ans.
- `V02-c2` › S'il se taisait un jour, le royaume tremblerait.
- `V02-c3` › Ton père est parti garder le roi à Cocorico, et toi tu rêves de le suivre.
- `V02-c4` › Ça me rappelle le masque qu'il t'avait offert, quand tu étais haut comme ça. Tu ne le quittais plus !

## Tom — Village ouest  (sprite Boy)

**Version 1 — [q_pot_rendu]**
- `V03-a1` › Mon pot de fleurs trône sur ma fenêtre, grâce à toi !
- `V03-a2` › Un conseil : n'embête pas les poules. Elles se vengent.

**Version 2 — [q_pot_trouve]**  _(effet : q_pot_rendu,rubis:30,insigne_q_tom)_
- `V03-b1` › Mon pot de fleurs ! Maman ne me grondera pas !
- `V03-b2` › Tiens, pour toi : des rubis, et un insigne que j'avais trouvé.

**Version 3 — [q_pot_pris]**
- `V03-c1` › Le vent a emporté mon pot dans un bois secret ! On dit qu'un sentier caché part de l'allée de la Forteresse, vers l'ouest. Cherche un sentier barré de ronces épaisses...

**Version 4 — [par défaut]**  _(effet : q_pot_pris)_
- `V03-d1` › Oh non, le vent a emporté le pot de fleurs de Maman !
- `V03-d2` › Il a volé dans un bois dont personne ne connaît l'entrée. Tu peux le retrouver pour moi ? Tu as ton épée : les ronces, ça se coupe !

## Cuisinière Odette — Village ouest  (sprite Villager)

**Version 1 — [par défaut]**
- `V04-a1` › Quelle belle journée ! Une cuisine sans fleurs sur la table, ce n'est pas une cuisine.
- `V04-a2` › Tu as un petit jardin de fleurs, au bout du sentier ? Un bouquet sur la table, ça change tout ! (Romane et Valentine vendent des graines de fleurs.)

## Le vendeur — Place du Coq  (sprite Vendeur)  · lance : maison

**Version 1 — [maison_achetee]**
- `V05-a1` › Alors, ça te plaît, ta maison ? Prends soin du jardin !

**Version 2 — [terrain_nettoye]**  _(effet : vendeur_calme)_
- `V05-b1` › Tu as chassé tous les gobelins ?! Je ne m'y attendais pas...
- `V05-b2` › Sans eux, ma maison ne vaut plus 4000 rubis : je te la laisse à 200 !

**Version 3 — [par défaut]**
- `V05-c1` › Psst ! Je vends ma maison, au bout du sentier, au sud de chez Maman : 4000 rubis !
- `V05-c2` › Mais personne n'en veut : une bande de gobelins campe devant la porte.
- `V05-c3` › Si quelqu'un les chassait, je baisserais mon prix à 200 rubis...

## L'ermite — Sentier 2  (sprite Ermite)

**Version 1 — [terrain_nettoye]**
- `V06-a1` › Plus un monstre au bout du sentier ! Je t'offrirais bien un champignon... mais ils sont tous à moi. Hi hi !

**Version 2 — [secret_ermite]**
- `V06-b1` › Alors, ce petit trésor ? Les ronces gardent bien leurs secrets.

**Version 3 — [par défaut]**
- `V06-c1` › Hé hé ! Un visiteur dans mon sous-bois !
- `V06-c2` › Les gens vont à la propriété sans me dire bonjour.
- `V06-c3` › Un conseil, petit garde : les ronces épaisses, tout au bout à gauche, cachent parfois un trésor. Coupe-les à l'épée !
- `V06-c4` › Et méfie-toi des gobelins : ils sont plus gentils qu'ils en ont l'air... un peu.

## Capitaine Aubrac — Village est  (sprite KnightGold)

**Version 1 — [fin_paix]**  _(effet : armure_doree)_
- `V07-a1` › Recrue ! Le Gardien de la Forteresse m'a parlé de toi.
- `V07-a2` › Tu as baissé ton épée devant lui... Il faut plus de courage pour cela que pour frapper.
- `V07-a3` › Agenouille-toi. ... Par le coq qui chante à l'aube, je te fais GARDE DU ROYAUME.
- `V07-a4` › Bienvenue dans la Garde. Ta mère va être si fière ! Et ton père, à Cocorico, quand je lui écrirai !
- `V07-a5` › Prends aussi cette armure dorée : c'est celle des gardes du roi. Elle est à toi !
- `V07-a6` › La lance, en revanche, c'est l'arme des gardes de Cocorico : tu la mériteras là-bas, pas avant.

**Version 2 — [fin_combat]**  _(effet : armure_doree)_
- `V07-b1` › Recrue ! Le Gardien de la Forteresse m'a parlé de toi.
- `V07-b2` › Tu l'as vaincu en l'observant, sans colère. C'est ainsi que se bat un garde.
- `V07-b3` › Agenouille-toi. ... Par le coq qui chante à l'aube, je te fais GARDE DU ROYAUME.
- `V07-b4` › Bienvenue dans la Garde. Ta mère va être si fière ! Et ton père, à Cocorico, quand je lui écrirai !
- `V07-b5` › Prends aussi cette armure dorée : c'est celle des gardes du roi. Elle est à toi !
- `V07-b6` › La lance, en revanche, c'est l'arme des gardes de Cocorico : tu la mériteras là-bas, pas avant.

**Version 3 — [fragment_gauche]**
- `V07-c1` › Une aile complète ! Je n'y croyais plus.
- `V07-c2` › Mais ce n'est que la moitié du blason : l'aile droite t'attend, et au centre, l'épreuve finale.
- `V07-c3` › Repose-toi, recrue. Tu l'as mérité.

**Version 4 — [capitaine_vu]**
- `V07-d1` › Alors, cette épreuve ? La Forteresse est au nord du village.
- `V07-d2` › Souviens-toi : observer, réfléchir, et frapper seulement ce qui doit l'être.

**Version 5 — [par défaut]**  _(effet : capitaine_vu)_
- `V07-e1` › Te voilà enfin, recrue ! L'épreuve d'adoubement t'attend à la Forteresse, au nord du village.
- `V07-e2` › Deux ailes et un corps : voilà la forme de la Forteresse. Observe, réfléchis.
- `V07-e3` › Un garde ne se bat pas pour rien : il comprend d'abord. Va, et reviens avec l'honneur.

## Soldat Merle — Village est  (sprite Villager3)

**Version 1 — [plume4]**
- `V08-a1` › La quatrième plume ? Des sentinelles qui tournent la tête ? Brr. Reste dans l'ombre, c'est le conseil d'un vétéran.

**Version 2 — [par défaut]**
- `V08-b1` › Dix ans de garde et je n'ai jamais vu le fond de la Forteresse.
- `V08-b2` › Les plumes de l'aile gauche sont de plus en plus longues, dit-on. Mystère !

## Fermière Jeanne — Ferme  (sprite Villager5)  · lance : oeufs

**Version 1 — [par défaut]**
- `V09-a1` › Mes poules pondent comme jamais !
- `V09-a2` › Mais les œufs se cassent vite sur l'herbe...
- `V09-a3` › Ramasse-les en marchant dessus avant qu'ils éclatent : un œuf doré vaut trois points !
- `V09-a4` › 40 secondes. Prêt ? C'est parti !

## Paysan Léon — Champ  (sprite Villager2)  · lance : champ

**Version 1 — [ruban_champ_or]**
- `V10-a1` › La terreur des herbes folles ! Tu en redemandes ? C'est parti !

**Version 2 — [par défaut]**
- `V10-b1` › Mon champ pousse plus vite que je ne le fauche !
- `V10-b2` › Coupe tout ce que tu peux en 40 secondes : chaque rubis trouvé est à toi.
- `V10-b3` › On dit qu'un rubis violet dort sous une touffe qui scintille... Prête ? C'est parti !

## Pêcheur Bastien — Rivière  (sprite Villager4)

**Version 1 — [q_jarre_rendu]**
- `V11-a1` › Les poissons mordent comme jamais ! Merci, petit.

**Version 2 — [q_jarre_trouve]**  _(effet : q_jarre_rendu,rubis:40)_
- `V11-b1` › Ma jarre d'appâts ! Les vers sont tous là.
- `V11-b2` › Les poissons vont se régaler. Tiens, ta part !

**Version 3 — [q_jarre_pris]**
- `V11-c1` › Ma jarre d'appâts, je l'ai posée près de la ferme, à l'est de la rivière. Elle sent mauvais : tu la trouveras !

**Version 4 — [par défaut]**  _(effet : q_jarre_pris)_
- `V11-d1` › Chut ! Tu fais fuir les poissons.
- `V11-d2` › Dis, tu ne pourrais pas me ramener ma jarre d'appâts ? Je l'ai oubliée près de la ferme, à l'est de la rivière.

**Version 5 — [par défaut]**
- `V11-e1` › Chut ! Tu fais fuir les poissons.
- `V11-e2` › Cette rivière coupe le pays en deux. Le pont est tout ce qu'il y a de plus sûr... enfin, je crois.
- `V11-e3` › Au sud, c'est la route du royaume. Mais la garde en interdit l'accès aux recrues.

## Garde de la route — Route du sud  (sprite Villager3)

**Version 1 — [epreuve_reussie]**
- `V12-a1` › Garde du royaume ! La route est ouverte pour toi... mais pas encore aujourd'hui : le capitaine veut te voir.

**Version 2 — [par défaut]**
- `V12-b1` › Halte ! Cette route mène au royaume.
- `V12-b2` › Elle est fermée aux recrues. Passe d'abord l'épreuve d'adoubement, à la Forteresse.

## Jardinier Anselme — Verger  (sprite OldMan)

**Version 1 — [q_seau_rendu]**
- `V13-a1` › Mes pommiers te remercient, et mon dos aussi !
- `V13-a2` › Ceux qui montent à la Forteresse par l'aile gauche passent toujours par ici. Prends ton temps : l'épreuve ne se gagne pas en courant.

**Version 2 — [q_seau_trouve]**  _(effet : q_seau_rendu,rubis:25,graine:navet:2)_
- `V13-b1` › Mon seau ! Tu l'as retrouvé !
- `V13-b2` › Tiens, pour ta peine : des rubis et des graines de navet. Fais-les pousser dans ton jardin !

**Version 3 — [q_seau_pris]**
- `V13-c1` › Mon seau doit traîner près de la rivière, au sud de la place. J'y ai fait boire mon âne hier.

**Version 4 — [par défaut]**  _(effet : q_seau_pris)_
- `V13-d1` › Mes pommiers ont vu passer bien des recrues.
- `V13-d2` › Dis-moi, petit : j'ai perdu mon seau en revenant de la rivière. Tu voudrais bien le chercher ? Il doit être près de l'eau, au sud de la place.

## Soldat Hugues — Terrain de la garde  (sprite Villager3)

**Version 1 — [par défaut]**
- `V14-a1` › Un, deux ! Un, deux ! Le matin, la garde s'entraîne ici.
- `V14-a2` › Les recrues ne sont pas obligées de venir. Mais les meilleures le font.

## Romane — Intérieur boutique  (sprite Romane)  · lance : boutique

**Version 1 — [!maison_achetee]**
- `V15-a1` › Bienvenue Chez Romane et Valentine ! Meubles, tapis, graines pour le jardin...
- `V15-a2` › Mais il te faut une maison d'abord : le vendeur, sur la place, en a une au bout du sentier. Elle est gardée par des gobelins... Les chasser la rendrait bien moins chère !

**Version 2 — [rosine_vue]**
- `V15-b1` › Te revoilà ! Un meuble, des graines pour ton jardin ?

**Version 3 — [par défaut]**  _(effet : rosine_vue)_
- `V15-c1` › Bienvenue Chez Romane et Valentine : décorations pour la maison !
- `V15-c2` › Meubles, tapis, graines, tout se paie en rubis. Coupe les herbes hautes, casse les pots : tu en trouveras partout.
- `V15-c3` › Les meubles arrivent dans la malle de ta maison.

## Valentine — Intérieur boutique  (sprite Valentine)  · lance : boutique

**Version 1 — [!maison_achetee]**
- `V16-a1` › Coucou ! Ici, c'est la boutique de ma soeur Romane et moi.
- `V16-a2` › Reviens quand tu auras une maison à décorer : on a de quoi la rendre douillette !

**Version 2 — [par défaut]**
- `V16-b1` › Oh, un client ! Regarde les papiers peints, ils viennent d'arriver !
- `V16-b2` › Et si tu cultives un potager, nous rachetons tes légumes.

## Maman — Intérieur maison de Maman  (sprite Woman)

**Version 1 — [epreuve_reussie]**
- `V17-a1` › Garde du royaume ! Mon fils, garde du royaume !
- `V17-a2` › Ton père va être si fier de toi. Je lui écris tout de suite ! Viens, le repas de fête est prêt !

**Version 2 — [fragment_gauche]**
- `V17-b1` › Mon fils, la moitié du blason ! Je vais préparer un grand repas.
- `V17-b2` › Mais d'abord, va te reposer.

**Version 3 — [capitaine_vu]**
- `V17-c1` › Le capitaine t'a parlé ? Alors file à la Forteresse, et fais attention à toi !

**Version 4 — [par défaut]**
- `V17-d1` › Bien dormi ? Aujourd'hui, c'est ton grand jour !
- `V17-d2` › Le capitaine Aubrac t'attend à la caserne, à l'est de la place du village.
- `V17-d3` › Ton père a commencé comme ça, lui aussi.
- `V17-d4` › Et regarde dans le coffre : ton vieux masque, celui qu'il t'avait offert quand c'était la mode ! Tu ne le quittais plus... Tu l'as porté des mois. Je l'ai gardé pour toi.

## Soldat Gilles — Intérieur caserne  (sprite Villager3)

**Version 1 — [par défaut]**
- `V18-a1` › Ici dorment les recrues de la garde royale.
- `V18-a2` › Ne touche pas aux lits, on dit qu'ils sont habités... par des puces.

## Maître Tirard — Intérieur stand de tir  (sprite Villager4)  · lance : tir

**Version 1 — [par défaut]**
- `V19-a1` › Approchez, approchez ! Le grand jeu du stand de la Garde !
- `V19-a2` › Des pots vont apparaître sur l'étagère du fond. Casse-les à coups d'épée avant qu'ils ne disparaissent !
- `V19-a3` › 30 secondes, 8 pots pour le bronze, 14 pour l'argent, 20 pour l'or. Prête ? C'est parti !

## Garde de la Forteresse — Temple droit  (sprite Villager3)

**Version 1 — [par défaut]**
- `V20-a1` › Halte, recrue ! Cette aile ne s'ouvre qu'à celui qui a réussi l'aile gauche.
- `V20-a2` › Va d'abord l'affronter. Reviens quand tu en rapporteras le symbole.

## Le Gardien (boss final)
- `GARDIEN-garde-a` › Recrue... Tu as rassemblé les deux ailes du coq. Rares sont ceux qui arrivent jusqu'ici.
- `GARDIEN-garde-b` › Je suis le Gardien de la Forteresse. Depuis des siècles, je mets à l'épreuve ceux qui veulent servir la Garde.
- `GARDIEN-garde-c` › Ton épée est prête, je le vois. Alors dis-moi : que fais-tu face à moi ?  [choix : Combattre / Baisser mon épée]
- `GARDIEN-garde-d` › Te revoilà debout. Alors, recrue... que choisis-tu cette fois ?  [après une défaite]
- `GARDIEN-paix-a` › ... Tu baisses ton épée ?
- `GARDIEN-paix-b` › Beaucoup de recrues ont foncé sur moi sans réfléchir. Toi, tu as choisi de comprendre avant de frapper.
- `GARDIEN-paix-c` › Un garde ne choisit pas toujours la violence pour tout résoudre. C'est la plus difficile des leçons.
- `GARDIEN-paix-d` › Tu as réussi l'épreuve, recrue. Retourne au village : le capitaine t'attend.
- `GARDIEN-combat-a` › Hm... Tu as vu ma faiblesse : je fonce sans réfléchir. Toi, tu as observé, puis frappé au bon moment.
- `GARDIEN-combat-b` › C'est cela, la force d'un garde : pas la colère, le discernement.
- `GARDIEN-combat-c` › Tu as réussi l'épreuve, recrue. Retourne au village : le capitaine t'attend.

## Le vendeur — achat de la maison (après les gobelins)
- `MAISON-a` › Plus de gobelins : au lieu de 4000 rubis, ma maison te coûte 200 rubis. Marché conclu ?  [choix : Acheter / Pas maintenant]
- `MAISON-b` › Tu as X rubis. La maison, le jardin, tout est à toi.

## Habitants des mini-jeux : « Ton record : X. Tu veux rejouer ? » [Rejouer / Pas maintenant]


## Inscriptions et messages (pas des voix, mais à relire)
- `INSCR-D2a` › « Le rouge m'insupporte. Seul un sol d'un bleu uniforme ouvrira le chemin vers la plume. »
- `INSCR-5e` › « Je dors dans la pierre jusqu'à l'aube. Qu'un rayon de soleil touche mon cœur, et je chanterai pour toi. »
- `PANNEAU-sentier` › Un vieux panneau : « Terrain à vendre. Voir le vendeur. Bien isolé. »
- `PORTE-fermee` › La porte est fermée à clé.
- `FERME-grange` › La grange est fermée à clé.

---
Total : 132 répliques, 9945 caractères (quota gratuit ElevenLabs ≈ 10 000 par mois).
