# AUTO TAPPER 2

Application Android Flutter/Kotlin de tapotements répétitifs sur des coordonnées
choisies par l'utilisateur. L'automatisation ne démarre qu'après une action dans
l'application et l'activation manuelle du service d'accessibilité Android.

## État de livraison

Le projet contient l'interface Flutter, le stockage local, le canal de plateforme
et un moteur natif utilisant `AccessibilityService.dispatchGesture`. Le moteur
exécute les points actifs successivement, avec un intervalle réglable de 50 à
2000 ms. Les points sont saisis en coordonnées physiques de l'écran (pixels).

Les éléments suivants ne sont pas inclus dans cette version: cibles flottantes
déplaçables au-dessus d'autres applications, barre flottante, publicité AdMob,
consentement publicitaire, profils de vitesse, limitation temporelle/séquences,
tests sur appareils réels, icônes de publication, signature, APK/AAB et fiche
Google Play. L'espace publicitaire présent dans l'interface est un emplacement
visuel et ne charge aucune publicité. Ces intégrations exigent des identifiants,
des autorisations et des validations indépendantes; elles ne sont pas simulées.

## Pré-requis

- Flutter stable avec Dart >= 3.3.
- Android SDK (API 35), Android Build Tools et JDK 17.
- Appareil Android ou émulateur pour tester le service d'accessibilité.

Le dépôt contient les configurations Gradle Kotlin DSL et les propriétés du
wrapper, mais pas les scripts `gradlew`/`gradlew.bat` ni le jar du wrapper.
Générez ces fichiers avec `flutter create --platforms=android .` depuis une
installation Flutter, puis vérifiez que cette commande conserve les
configurations Android du dépôt. Flutter renseigne également
`android/local.properties` avec le chemin du SDK.

## Développement et tests

```sh
flutter pub get
flutter analyze
flutter test
flutter build apk --release
```

Les coordonnées saisies sont des pixels physiques Android. Créez un point pour
chaque cible; l'ordre de la liste définit l'ordre d'exécution. Les points peuvent
être activés/désactivés et réordonnés depuis l'écran multiple. Les paramètres et
le compteur sont conservés localement avec `SharedPreferences` Android via le canal natif (aucun service de stockage réseau).

## Autorisation d'accessibilité

Android n'autorise pas l'application à injecter des gestes globaux sans un
`AccessibilityService` activé explicitement par la personne. Dans l'application,
ouvrez **Paramètres > Activer le service d'accessibilité**, puis sélectionnez
**AUTO TAPPER 2** dans les paramètres système. Cette autorisation n'est jamais
accordée automatiquement. Revenez dans l'application pour démarrer ou arrêter.

Le service déclare `canRetrieveWindowContent=false`, ne collecte aucun événement
de contenu, ne lit pas les frappes et ne transmet pas les coordonnées sur un
réseau. Il demande uniquement `canPerformGestures` et envoie les gestes définis
par l'utilisateur. Android peut suspendre/interrompre ces gestes; un arrêt est
alors appliqué.

Le manifeste déclare également la permission de superposition pour ouvrir la
page de paramètres Android, mais le build actuel n'affiche pas de fenêtre
flottante et ne demande pas cette permission automatiquement.

## Intégration Flutter / Kotlin

`lib/native/platform_channel.dart` appelle le canal
`auto_tapper_2/native`, enregistré dans `MainActivity.kt`. Les méthodes
vérifient l'activation manuelle, ouvrent les pages de paramètres, démarrent,
mettent en pause ou arrêtent une session et exposent le compteur.
`AutoTapAccessibilityService.kt` sérialise chaque geste sur le thread principal,
utilise un callback pour avancer au point suivant et annule les tâches lors d'un
arrêt ou d'une interruption Android.

## Publicité, confidentialité et publication

Aucun SDK publicitaire ni identifiant publicitaire n'est configuré. Avant une
intégration AdMob, créer un compte, utiliser d'abord les identifiants de test,
mettre en place le consentement applicable et vérifier les politiques AdMob et
Google Play. Une déclaration d'usage d'accessibilité et une politique de
confidentialité publique sont également nécessaires avant publication; la
présente documentation ne remplace pas ces éléments.

Ne pas ajouter de clé de signature, mot de passe ou identifiant de production au
dépôt. Avant publication, générer une clé hors dépôt, configurer la signature
via un fichier local ignoré par Git, construire un AAB et vérifier les exigences
actuelles de Google Play, notamment la politique des services d'accessibilité.
