#!/bin/sh
# Publie une version d'Amaran Compagnon sur GitHub (spec du deploiement d'Amaran Compagnon, section 5 ; repris de
# Halo Compagnon) : verifications, numeros, compilation Release signee par le Developer ID de Djoko et notarisee,
# .dmg signe par Sparkle (cle du trousseau), controle d'anonymisation, version publiee (etiquette compagnon-vX.Y.Z, avec le .dmg),
# puis le flux des mises a jour (apps/macos/appcast.xml, qui garde toutes les versions) commite sur main et pousse
# aussitot, .dmg sur le Bureau. Le .dmg porte aussi la licence de Sparkle 2.10.0 (Outils/Sparkle-LICENSE.txt, le
# fichier LICENSE de l'etiquette 2.10.0, entier) ; le commit du flux est signe Djoko-cli, a l'adresse noreply de GitHub.
# La logique est dans Outils/publication.py (identique a l'octet a celui de Maillage Thread et de Halo Compagnon),
# ses tests dans Outils/tests.
#   apps/macos/Outils/publier.sh X.Y.Z [--sans-bureau]
# La repetition, sans GitHub ni Bureau, avec la cle du trousseau, ou une paire d'essai :
#   apps/macos/Outils/publier.sh X.Y.Z --repetition DOSSIER --url-base URL [--cle-privee FICHIER --cle-publique CLE]
#                                      [--trousseau TROUSSEAU] [--sans-tests]
# SPARKLE_BIN : le dossier bin de l'archive de Sparkle 2.10.0 (sign_update, generate_keys), obligatoire hors repetition.
# Depuis la 1.0.1 (decision de Djoko du 12/10/2026), les versions publiees sont signees par son Developer ID et
# notarisees : NOTARISER=1 et PROFIL_NOTARISATION=djoko-notarisation (le profil que notarytool store-credentials a
# range dans le trousseau) par defaut. La 1.0.0 l'etait par le certificat auto-signe « Djoko-cli Code Signing ».
# Produits : apps/macos/build/publication/X.Y.Z/ ; compilation dans DD (par defaut, a part :
# DerivedData/amaran-compagnon-publication). Le numero de compilation compte les commits de tout le depot.
# Les tests : l'app (francais, puis anglais), l'outil de publication, les tests natifs du pont et l'outil des cles.
set -eu
cd "$(dirname "$0")/.."
# L'identite de signature de la version publiee, a ce seul endroit : le Developer ID de Djoko, trouve dans le
# trousseau par son prefixe (son nom complet porte le nom legal du titulaire : il n'est ecrit nulle part ici).
IDENTITE_SIGNATURE=${IDENTITE_SIGNATURE:-Developer ID Application}
NOTARISER=${NOTARISER:-1}
PROFIL_NOTARISATION=${PROFIL_NOTARISATION:-djoko-notarisation}
export NOTARISER PROFIL_NOTARISATION
# Le cliquet du Developer ID : depuis la 1.0.1, une version publiee n'est jamais signee autrement (un retour au
# certificat auto-signe ramenerait l'alerte « l'app differe » de macOS et le blocage de Gatekeeper). La repetition
# seule peut signer autrement.
repetition=0
for x in "$@"; do
  case $x in --repetition|--repetition=*) repetition=1;; esac
done
if [ $repetition = 0 ] && { [ "$IDENTITE_SIGNATURE" != "Developer ID Application" ] || [ "$NOTARISER" != 1 ]; }; then
  echo "publier.sh : une version publiee est signee par le Developer ID et notarisee (IDENTITE_SIGNATURE, NOTARISER)" >&2
  exit 1
fi
DD=${DD:-$HOME/Library/Developer/Xcode/DerivedData/amaran-compagnon-publication}
# Le numero de compilation compte les commits : un clone superficiel donnerait 1, que l'app prend pour une
# compilation de travail (jamais de mise a jour). Il faut un clone complet.
if [ "$(git rev-parse --is-shallow-repository)" != false ]; then
  echo "publier.sh : clone superficiel (ou hors git) ; publier depuis un clone complet" >&2
  exit 1
fi
export DD
exec /usr/bin/python3 Outils/publication.py publier "$@" --identite "$IDENTITE_SIGNATURE" \
  --auteur Djoko-cli --etiquette compagnon-v --flux appcast.xml --licence Outils/Sparkle-LICENSE.txt \
  --nom-app "Amaran Compagnon" --fichier Amaran-Compagnon --depot-github Djoko-cli/amaran-matter-thread \
  --projet AmaranCompagnon.xcodeproj --schema AmaranCompagnon --cible AmaranCompagnon \
  --test 'xcodegen generate --quiet && xcodebuild -project AmaranCompagnon.xcodeproj -scheme AmaranCompagnon -destination platform=macOS -derivedDataPath "$DD" test' \
  --test 'xcodebuild -project AmaranCompagnon.xcodeproj -scheme AmaranCompagnon -destination platform=macOS -derivedDataPath "$DD" -testLanguage en -testRegion US test' \
  --test '/usr/bin/python3 -m unittest discover -s Outils/tests' \
  --test 'cd ../.. && sh tests/hote/lancer.sh && cd outils && /usr/bin/python3 -m unittest test_cles_amaran' \
  --textes AmaranCompagnon/Ressources/Localizable.xcstrings --textes AmaranCompagnon/Ressources/InfoPlist.xcstrings \
  --textes AmaranCompagnon/Ressources/Titres.xcstrings --textes AmaranProtocole/Localizable.xcstrings
