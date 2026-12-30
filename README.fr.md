# tkdiff-next

*[English version](README.md)*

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
  WinXMerge   ██                                               0,39 s
  tkdiff-next ██                                               0,52 s
  kdiff3      ██                                               0,51 s
  Meld        ██████                                           1,52 s

5 000 lignes (850 Ko)
  WinXMerge   ███                                              0,64 s
  tkdiff-next ██████                                           1,56 s
  kdiff3      █████████████                                    3,21 s
  Meld        ████████████████                                 4,03 s

50 000 lignes (2,2 Mo)
  WinXMerge   █████                                            1,18 s
  tkdiff-next █████████████████████                            5,19 s
  kdiff3      █████████████████████████████████                8,38 s
  Meld        ██████████████████████████████████████████████  11,54 s
```

| Fichiers | WinXMerge | tkdiff-next | kdiff3 | Meld |
|---|---|---|---|---|
| 200 lignes (21 Ko) | **0,39 s** | 0,52 s | 0,51 s | 1,52 s |
| 5 000 lignes (850 Ko) | **0,64 s** | 1,56 s | 3,21 s | 4,03 s |
| 50 000 lignes (2,2 Mo) | **1,18 s** | 5,19 s | 8,38 s | 11,54 s |

### Mémoire (PSS, en Mo)

| Fichiers | WinXMerge | tkdiff-next | kdiff3 | Meld |
|---|---|---|---|---|
| 200 lignes (21 Ko) | 46 | **20** | 79 | 91 |
| 5 000 lignes (850 Ko) | 54 | **30** | 88 | 101 |
| 50 000 lignes (2,2 Mo) | 131 | **69** | 123 | 157 |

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
- Machine laissée au repos ; la charge, due surtout aux mesures elles-mêmes, est
  montée au plus à 7,8.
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
