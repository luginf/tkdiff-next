import random
# Crée les trois paires de fichiers d'essai dans le dossier courant
random.seed(7)
words = ("le la de des un une jardin maison rivière montagne lumière fenêtre voyage "
         "histoire chemin village matin saison lecture chapitre forêt nuage pierre").split()
def para(n): return " ".join(random.choice(words) for _ in range(n)).capitalize() + "."
def pair(name, count, lengths, every):
    left = [para(random.choice(lengths)) if i % 2 == 0 else "" for i in range(count)]
    right = list(left)
    for i in range(0, count, every):
        w = right[i].split(" ")
        w[len(w) // 2] = "modifié"
        right[i] = " ".join(w)
    for i in range(count - every // 2, 0, -every * 3):
        right.insert(i, "Ligne ajoutée à droite.")
    for side, data in (("a", left), ("b", right)):
        with open(f"{name}-{side}.txt", "w") as f:
            f.write("\n".join(data) + "\n")
pair("lettre", 200, [8, 25, 60], 20)
pair("roman", 5000, [8, 25, 60, 90], 50)
pair("gros", 50000, [8, 12, 16], 500)
