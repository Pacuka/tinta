# Tinta-számlap (Wear OS)

Watch Face Format (XML, programkód nélkül) számlap. Az adatokat a Tinta óra-app
komplikációjából kapja (`TintaComplicationService`): Tinta-kör (az óra haladása),
tantárgy · terem, hátralévő idő. A dátum a rendszeré.
Körben négy ív van: fent az akku, jobbra a tanóra, lent a pulzus, balra a lépések; az idő fölött az időjárás.
A lépés, a pulzus és az időjárás helye cserélhető (alapból Samsung-órán működik mind; máshol a lépés).
Ha nincs adat, a helye üres. A számlap szerkesztőjében: 11 kész sablon, vagy „Saját színek” (elemenként
24 szín, ebből 10 átmenetes), háttér, az ívek vastagsága, az akku mintája, az idő betűje és a másodperc.
Az ikonok: Material Symbols (Apache-2.0).

A `watchface.xml` és a `strings.xml` generált: `python3 tools/generate_watchface.py watchface/src/main/res/raw/watchface.xml watchface/src/main/res/values/strings.xml`.

Építés: `./gradlew :watchface:assembleRelease` → `watchface/build/outputs/apk/`.
Telepítés: `adb install watchface-release.apk`, majd az órán a számlapválasztóban „Tinta”.

A Gradle-váz a Google `android/wear-os-samples` WatchFaceFormat mintájából indult (Apache-2.0).
