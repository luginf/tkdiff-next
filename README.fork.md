# TkDiff, version modifiée

Base : TkDiff 6.0 (SourceForge), GPL v2 ou ultérieure, voir `LICENSE.txt`.

Ajouts :

- retour à la ligne, les deux côtés restant alignés (View > Wrap Lines) ;
- saisie dans les deux panneaux, annuler (Ctrl+Z), rétablir (Ctrl+Y),
  enregistrer (Ctrl+S), demande de confirmation en quittant ;
  la comparaison reprend dès que la saisie s'arrête ;
- colonne neutre entre les panneaux avec des flèches pour copier un bloc
  d'un côté à l'autre.

Dans les panneaux, les touches à une lettre de TkDiff (`n`, `p`, `e`, etc.)
servent à écrire. À la place : Alt+Haut / Alt+Bas (différence précédente /
suivante), Alt+Droite / Alt+Gauche (copier la différence courante).

Les fichiers qui ne sont pas en UTF-8 sont lus et réécrits en Latin-1, les fins
de ligne CRLF sont conservées, comme l'absence de saut de ligne final.

Lancer : `./tkdiff fichier1 fichier2`
Tests : `xvfb-run -a wish tests/run.tcl`
