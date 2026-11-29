# Tinta-számlap (Wear OS) – terv

**Dátum:** 2026-11-29 · **Állapot:** jóváhagyva (tulajdonos: „menjen”)

## Miért
Az órás Tinta eddig csak appként és csempeként/komplikációként létezett. A tulajdonos
számlapként is akarja: az óra főképernyőjén legyen ott az idő és a Tintából a mostani/következő
óra. Utána jönnek az óra-app animációi (külön munka).

## Cél / nem cél
- **Cél (Wear OS 5+, WFF 2):** Tinta-számlap, ami alapból a Tinta komplikációjából mutatja az órát, a hátralévő időt,
  a termet és a Tinta-kört (az óra/szünet haladása). AOD (elsötétített) változattal.
- **Nem cél most:** Watch Face Push (Wear OS 6+, az app maga telepíti) – később; számlap a
  Play Áruházba; új adatok a komplikációban.
- **Bukás lenne:** ha a számlap üres, amíg a felhasználó kézzel nem választja ki a Tinta
  komplikációt; vagy ha AOD-ban sokat fogyaszt (nagy világos felületek).

## Megközelítések
1. **Watch Face Format (XML, kód nélkül), külön APK** – *választott.* A Google 2026. jan. 14.
   óta csak ezt engedi új számlapnak; a régi AndroidX/WSL számlapokat a Play nem telepíti.
2. Régi, Kotlinban rajzolt AndroidX-számlap az óra-appon belül – kivezetett, nem jövőálló.
3. Watch Face Push az óra-appból – csak Wear OS 6+, és a WFF-csomag így is kell; később ráépíthető.

## Döntések (tulajdonos)
- Kinézet: **A és B vegyítve**: mutatós óra + Tinta-kör a szélén + középen tantárgy, hátralévő
  idő, terem. A számlap-szerkesztőben **„Mutatós / Digitális”** kapcsoló (digitálisnál nagy
  óra:perc a mutatók helyén). Alapértelmezés: mutatós.
- Emulátor: Wear OS 7.0 (`tinta-wear-7`) + Wear OS 5 (`tinta-wear`) – mindkettőn mennie kell.

## Felépítés
- Új modul: `folio_wear_face/` – csak erőforrások (`AndroidManifest.xml` `hasCode="false"`,
  `res/raw/watchface.xml`, `res/xml/watch_face_info.xml`, előnézet, betűk/ikonok).
  Csomagnév: `hu.pacuka.tinta.watchface`. Ugyanazzal a kulccsal aláírva, mint az óra-app.
- **Adat:** egy RANGED_VALUE komplikációhely (Tinta-kör + szöveg + cím = terem) és egy LONG_TEXT
  hely (tantárgy · terem / következő óra). `DefaultProviderPolicy` → elsődlegesen
  `hu.pacuka.tinta/app.zan1456.folio.wear.glance.TintaComplicationService`, tartalék: rendszer.
- **Engedély nélkül adat:** a Tinta komplikáció-szolgáltatásba `SAFE_WATCH_FACES` meta-adat a
  számlap csomagnevével, így a saját számlapunk kérdés nélkül kapja az adatot.
- Színek: Kobalt (#2440C8, #93A5FF), sötét háttér; AOD: csak körvonalak és szöveg, fekete háttér.
- WFF-verzió: 2 (Wear OS 5+ … 7). A Wear OS 4 (WFF 1) támogatását csak akkor, ha olcsó.

## Telepítés / kiadás
- `tool/release.sh` építse meg a számlap APK-t is (`tinta-szamlap-X.Y.Z.apk`) a kiadás mellé.
- `wear-os.md`: +1 lépés (`adb install tinta-szamlap.apk`), majd a számlapválasztóban „Tinta”.

## Tesztelés
- WFF-validátor (Google `wff-validator`) a buildben.
- Emulátoron (WO7 + WO5) demó adatokkal: mutatós és digitális mód, AOD, a komplikáció
  alapból Tinta, óra/szünet/szabad nap állapot. Képernyőképek a tulajdonosnak.

## A készítőre bízva
Pontos méretek, betűméretek, a mutatók stílusa, a kör vastagsága, előnézeti kép.
