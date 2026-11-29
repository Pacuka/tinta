# Tinta-számlap (Wear OS)

Watch Face Format (XML, programkód nélkül) számlap. Az adatokat a Tinta óra-app
komplikációjából kapja (`TintaComplicationService`): Tinta-kör (az óra haladása),
tantárgy · terem, hátralévő idő. A számlap szerkesztőjében: Mutatós / Digitális.

Építés: `./gradlew :watchface:assembleRelease` → `watchface/build/outputs/apk/`.
Telepítés: `adb install watchface-release.apk`, majd az órán a számlapválasztóban „Tinta”.

A Gradle-váz a Google `android/wear-os-samples` WatchFaceFormat mintájából indult (Apache-2.0).
