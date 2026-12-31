# AUTO TAPPER 2

Application Android Flutter/Kotlin de tapotements répétitifs sur des coordonnées
choisies par l'utilisateur. L'automatisation ne démarre qu'après une action dans
l'application et l'activation manuelle du service d'accessibilité Android.

## État de livraison

Le projet contient l'interface Flutter, le stockage local, le canal de plateforme
et un moteur natif utilisant `AccessibilityService.dispatchGesture`. Le moteur
exécute les points actifs successivement, avec un intervalle réglable de 50 à
2000 ms. Les points sont saisis en coordonnées physiques de l'écran (pixels).

Le mode unique/multiple, les points numérotés et activables, leur ordre, les
profils de vitesse, les répétitions, la durée maximale et la pause entre
séquences sont configurables. Les statistiques affichent le total, la dernière
session, sa durée et le nombre de sessions. Une barre flottante Android
déplaçable fournit démarrer, pause/reprise, arrêt et masquage des cibles; les
cibles actives sont elles-mêmes déplaçables et leurs coordonnées sont
répercutées dans l'application.

Les éléments non terminés sont AdMob/UMP, les tests sur appareil réel, la
signature de publication et la fiche Google Play. L'espace publicitaire conservé
dans l'interface est un emplacement visuel et ne charge aucune publicité.

## Pré-requis

- Flutter stable >= 3.27 avec Dart >= 3.6.
- Android SDK (API 35), Android Build Tools et JDK 17.
- Appareil Android ou émulateur pour tester le service d'accessibilité.

Le dépôt contient les configurations Gradle Kotlin DSL et le Gradle Wrapper
8.10.2. Flutter et le SDK Android doivent être installés séparément. Configurez
`android/local.properties` avec `flutter.sdk` et `sdk.dir` (ce fichier est
ignoré par Git), puis lancez `flutter pub get`.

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

Pour utiliser les commandes et cibles flottantes, ouvrez **Paramètres > Barre
flottante et cibles** et accordez manuellement à Android l'autorisation
d'affichage par-dessus les autres applications. La permission est vérifiée à
chaque démarrage; l'application n'essaie jamais de l'activer elle-même. La barre
et chaque cible peuvent être déplacées. Les actions de tapotement restent
explicites: seul le bouton démarrer de la barre ou de l'application démarre le
moteur. Android peut arrêter le service en cas d'interruption système.

Une notification de session avec compteur, pause/reprise et arrêt est publiée
lorsque le tapotement démarre. Sur Android 13 et ultérieur, ouvrez
**Paramètres > Notifications de session** et autorisez les notifications
manuellement. L'application n'affiche pas de notification si Android ne l'a pas
autorisée; ce service n'est pas déclaré comme service au premier plan.

## Intégration Flutter / Kotlin

`lib/native/platform_channel.dart` appelle le canal
`auto_tapper_2/native`, enregistré dans `MainActivity.kt`. Les méthodes
vérifient l'activation manuelle, ouvrent les pages de paramètres, démarrent,
mettent en pause ou arrêtent une session et exposent le compteur.
`AutoTapAccessibilityService.kt` sérialise chaque geste sur le thread principal,
utilise un callback pour avancer au point suivant et annule les tâches lors d'un
arrêt ou d'une interruption Android.
`OverlayControlService.kt` affiche les fenêtres `TYPE_APPLICATION_OVERLAY`,
transmet les actions au service d'accessibilité et renvoie les déplacements de
cibles vers Flutter, où ils sont sauvegardés localement.
`SessionNotification.kt` affiche la notification uniquement pendant une session
active et traite ses commandes pause/reprise et arrêt.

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

## Compilation automatisée Android

`.github/workflows/android.yml` exécute `flutter pub get`, `flutter analyze`,
`flutter test`, `flutter build apk --release` et
`flutter build appbundle --release` avec Flutter 3.29.3 stable et Java 17 sur la
branche `feature/auto-tapper-2-android`. Les deux fichiers sont conservés comme
artefacts Actions pendant 14 jours. Aucun workflow ne crée de release GitHub ni
ne publie sur Google Play.

Sans secrets de signature, les builds release CI utilisent la clé debug Android:
l'APK peut être installé pour des tests, mais l'AAB n'est pas publiable. Pour
signer avec la clé de production, configurez les secrets GitHub
`ANDROID_KEYSTORE_BASE64`, `ANDROID_KEY_ALIAS`, `ANDROID_KEY_PASSWORD` et
`ANDROID_STORE_PASSWORD`. Le keystore est décodé uniquement dans le runner et
`android/key.properties` est ignoré par Git. Ne transmettez jamais ces valeurs
dans une conversation ni dans un commit.
