# tkdiff-next

Version modifiée de [TkDiff 6.0](https://sourceforge.net/projects/tkdiff/),
sous GPL v2 ou ultérieure (voir `LICENSE.txt`). Le README d'origine est dans
`README.txt`. Il faut Tcl/Tk 8.6.5 ou plus récent et la commande `diff`.

```
./tkdiff fichier1 fichier2
```

## Ce qui change

- retour à la ligne, les deux côtés restant alignés (View > Wrap Lines) ;
- saisie dans les deux panneaux, annuler (Ctrl+Z), rétablir (Ctrl+Y),
  enregistrer (Ctrl+S), confirmation en quittant ;
- la comparaison reprend dès que la saisie s'arrête ;
- colonne neutre entre les panneaux avec des flèches pour copier un bloc
  d'un côté à l'autre ;
- couleurs par défaut proches de Meld ;
- corrections : noms de fichiers contenant des espaces, des accolades ou des
  crochets, et première ligne coupée quand l'autre côté ajoute du texte avant.

Dans les panneaux, les touches à une lettre de TkDiff (`n`, `p`, `e`, etc.)
servent à écrire. À la place : Alt+Haut / Alt+Bas (différence précédente /
suivante), Alt+Droite / Alt+Gauche (copier la différence courante).

Les fichiers qui ne sont pas en UTF-8 sont lus et réécrits en Latin-1, les fins
de ligne CRLF sont conservées, comme l'absence de saut de ligne final.

## Limites connues

- La miniature à droite peut se décaler avec de longs paragraphes.
- Une sélection à la souris collée avec le bouton du milieu peut emporter les
  lignes vides d'alignement ; Ctrl+C et Ctrl+V ne le font pas.
- Deux fichiers qui ne diffèrent que par les fins de ligne ou l'encodage ne
  peuvent pas être réconciliés par les flèches.
- La fusion vers un troisième fichier oublie les choix à chaque nouvelle
  comparaison. La comparaison à trois n'a pas été testée.

## Performances

Mesures de décembre 2026 sur une machine Linux à 4 cœurs et 16 Go : Meld 3.22.2,
kdiff3 1.10.7, tkdiff-next, et une version modifiée (non publiée) de WinXMerge
0.59.

### Temps avant affichage stable, médiane de 5 lancements

```
200 lignes (21 Ko)
  WinXMerge   ██                                               0,38 s
  tkdiff-next ██                                               0,51 s
  kdiff3      ██                                               0,58 s
  Meld        ██████                                           1,61 s

5 000 lignes (850 Ko)
  WinXMerge   ███                                              0,68 s
  tkdiff-next ███████                                          1,65 s
  kdiff3      ██████████████                                   3,62 s
  Meld        ██████████████████                               4,47 s

50 000 lignes (2,2 Mo)
  WinXMerge   █████                                            1,33 s
  tkdiff-next ████████████████████                             4,95 s
  kdiff3      ████████████████████████████████████             9,11 s
  Meld        ██████████████████████████████████████████████  11,46 s
```

| Fichiers | WinXMerge | tkdiff-next | kdiff3 | Meld |
|---|---|---|---|---|
| 200 lignes (21 Ko) | **0,38 s** | 0,51 s | 0,58 s | 1,61 s |
| 5 000 lignes (850 Ko) | **0,68 s** | 1,65 s | 3,62 s | 4,47 s |
| 50 000 lignes (2,2 Mo) | **1,33 s** | 4,95 s | 9,11 s | 11,46 s |

### Mémoire (PSS, en Mo)

| Fichiers | WinXMerge | tkdiff-next | kdiff3 | Meld |
|---|---|---|---|---|
| 200 lignes | 46 | **19** | 80 | 90 |
| 5 000 lignes | 54 | **29** | 88 | 101 |
| 50 000 lignes | 130 | **68** | 123 | 157 |

### Place sur le disque, hors bibliothèques communes

| Logiciel | Taille propre | S'appuie sur |
|---|---|---|
| tkdiff-next | **0,95 Mo** | Tcl/Tk (environ 6,5 Mo) |
| Meld | 3,5 Mo | Python et GTK |
| kdiff3 | 6 Mo | Qt5 et les bibliothèques KDE |
| WinXMerge | 58 à 77 Mo (avec ou sans symboles) | Qt5, et environ 7 Go pour le compiler |

### Conditions et réserves

- Écran virtuel, retour à la ligne actif, fenêtre d'environ 1200 × 800, textes
  générés au hasard.
- « Affichage stable » : le processeur est redevenu calme. L'affichage des
  différences a été contrôlé à l'écran pour les quatre logiciels.
- La charge de la machine est montée à 8 pendant les gros fichiers. Un passage
  de contrôle donne le même classement (1,3 / 4,7 / 8,8 / 13,5 s).
- Meld et kdiff3 tournaient avec un profil neuf et un bus D-Bus privé, ce qui
  peut différer d'un bureau habituel.
- Seule l'ouverture est mesurée, pas la fluidité à la frappe ni au défilement.

Le script de mesure est dans `bench/`. Il utilise aujourd'hui une autre liste de
mots que celle des mesures ci-dessus, à longueurs comparables.

## Tests

```
xvfb-run -a wish tests/run.tcl
VARIANT=args xvfb-run -a wish tests/dialog.tcl
```
