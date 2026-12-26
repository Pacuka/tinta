<h1 align="left">
<img src="folio/assets/icons/ic_rounded.png" alt="Tinta ikon" width="30px" style="vertical-align: middle;">
<span style="vertical-align: middle;">Tinta</span>
</h1>

### Nem hivatalos e-napló alkalmazás az e-KRÉTA rendszerhez – tanulóktól, tanulóknak.

> A Tinta **nem hivatalos** alkalmazás, nem áll kapcsolatban az e-KRÉTA rendszer
> fejlesztőjével és üzemeltetőjével (Educational Development Informatikai Zrt.,
> korábban eKRÉTA Informatikai Zrt.). Az „e-KRÉTA” név a
> tulajdonosáé. Használata saját felelősségre történik.

> A Tinta **nem azonos a Tinta Napló** nevű alkalmazással. A Tinta 2026. október 26-án jelent meg,
> már ezzel a névvel és a tintapacás, tollheggyes ikonnal. A Tinta Napló egy másik, független KRÉTA-kliens,
> [más fejlesztőtől](https://github.com/mlnlbrt10/tinta-naplo): 2026. november 10-én reKRETA néven indult, és
> november 13-án lett belőle Tinta Napló. Ugyanazon a napon kapta a mostani ikonját is, amely nagyon hasonlít
> a Tintáéra (fehér tintapaca, benne kivágott töltőtollhegy). A két app nem kapcsolódik egymáshoz, és nem
> ugyanaz a kódjuk. A Tintát mindig a [Releases](https://github.com/Pacuka/tinta/releases/latest) oldalról
> vagy a [tinta.pacuka.hu](https://tinta.pacuka.hu)-ról töltsd le.

## Letöltés

- **Android:** a legfrissebb APK a [Releases](https://github.com/Pacuka/tinta/releases/latest) oldalon
  (`arm64` a legtöbb mai telefonra, `armeabi` a régebbiekre).
  F-Droidból vagy Droid-ify-ból is telepíthető: a saját tároló címe
  `https://tinta.pacuka.hu/fdroid/repo` (egy koppintással felvehető a [weboldalról](https://tinta.pacuka.hu/#letoltes)).
- **iPhone:** a `Tinta.ipa` ugyanott; telepítés AltStore-ral, lásd az
  [iPhone-os útmutatót](ipa-sideloading.md). AltStore-ban és SideStore-ban a Tinta forrásként is
  felvehető (`https://tinta.pacuka.hu/altstore.json`), így az új verziókról is szól.
- **Wear OS óra** (pl. Galaxy Watch4 vagy újabb): a `tinta-wear` fájl ugyanott; a telepítéshez
  számítógép kell, lásd a [Wear OS-útmutatót](wear-os.md). Az óra a telefonos Tintától kapja az
  adatokat, Androidos telefon kell hozzá.
- **Böngésző** (Chrome, Edge, Brave, Firefox): a KRÉTA weboldala Tinta-felülettel, külön
  bővítményként. Letöltés és leírás: [tinta-extension](https://github.com/Pacuka/tinta-extension).
- **reMarkable 2** tablet: külön app AppLoaddal, diákoknak, csak olvasásra.
  Telepítés és leírás: [tinta-remarkable](https://github.com/Pacuka/tinta-remarkable).

Androidon az app magától szól, ha új verzió érhető el.

> **Xiaomi / Redmi / POCO:** hogy az értesítések megbízhatóan jöjjenek, a
> *Beállítások → Alkalmazások → Tinta* menüben kapcsold be az **Automatikus indítást**,
> az **Akkumulátorkímélőnél** pedig válaszd a **Nincs korlátozás** lehetőséget.

## Mit tud?

- Jegyek, átlagok, statisztika, jegykalkulátor
- Órarend, házik (a beírás pontos idejével), számonkérések, hiányzások, üzenetek
- Módosult házi jelzése és a korábbi verziók visszanézése
- Üzenetek kukába rakása, visszaállítása és végleges törlése
- Élő értesítés az éppen tartó óráról (Androidon)
- Órarend-widget a kezdő- és a zárolási képernyőre (Androidon), az app témájának színeivel
- Elmaradó óra és helyettesítés jól láthatóan jelölve (ki tartja az órát)
- Értesítés új jegyről, üzenetről, házi feladatról és órarend-változásról –
  push-szerver nélkül, minden a telefonon fut, órák előtt is ránéz
- Belépés a KRÉTA hivatalos oldalán (a jelszót nem a Tinta kéri be), captchával is
- Az appban megnyitott üzenet a KRÉTA-ban is olvasottá válik
- Saját dizájn: tintacsík minden oldalon, amit egy kis toll rajzol meg; témák
  (Kobalt, Fekete-sárga, Petrol, Üveg, Material You)
- Névnapi és szülinapi köszöntés, vicces napi köszöntések
- Szülői fiók: igazolás beküldése (akár orvosi papír fotójával), fogadóóra-foglalás,
  üzenet a tanároknak, több gyerek egy appban
- Tanév rendje (szünetek, tanítás nélküli napok), LÉP/NÉP-programok, kérdőívek
- Wear OS óra-app: a mostani óra és a hátralévő idő, órarend, teendők, tanulmányi átlag, értesítések, számlap-kiegészítő és gyorsnézeti lap

## Adatvédelem

A Tinta nem gyűjt semmilyen statisztikát, és magától nem küld hibajelentést. A
tanulmányi adataid csak a telefonod és a KRÉTA szerverei között közlekednek,
titkosított kapcsolaton. A bejelentkezési adatok nem kerülnek a telefon felhőmentésébe.

Más szerverhez csak ezekben az esetekben fordul az app:

- **GitHub:** új verzió keresése (személyes adat nélkül), illetve ha egy hibánál a
  „Hiba jelentése” gombot választod – ilyenkor egy előre kitöltött hibajegy nyílik
  meg, és beküldés előtt látod, mi kerül bele.
- **Google Fonts:** csak ha a beállításokban másik betűtípust választasz.

A `tinta_push_firebase` mappában van egy Firebase-es push-kiegészítő, de ki van
kapcsolva, és egyik kiadott APK-ban sincs benne. Csak akkor kapcsolnám be, ha a
KRÉTA engedélyt adna arra, hogy push-értesítést küldjön a Tintának. Ha ez nem
történik meg, a kiegészítőt eltávolítom.

## Hogyan készül?

A Tinta kódjának nagy részét a Claude nevű AI írja. Én mondom meg, mit csináljon,
átnézem, és kiadás előtt kipróbálom. A Dartot még tanulom: a kódot nagyjából értem,
de nem minden részét látom át egyedül.

- Arról, hogy mi kerüljön az appba, hogyan nézzen ki és mikor jelenjen meg, én döntök.
- Kiadás előtt valódi telefonon, saját diák- és szülői fiókkal próbálom ki. Amit
  élesben nem lehet (pl. igazolás, fogadóóra-foglalás), azt egy tesztszerveren.
- Automatikus tesztek is futnak.

## Honnan származik?

A Tinta a [Folio](https://github.com/Zan1456/folio) (Zan) továbbfejlesztése, ami a
Filc / reFilc / Firka-Legacy alkalmazásokra épül. Köszönet minden korábbi fejlesztőnek!

## Közreműködők

- [Roli4441](https://github.com/Roli4441): ötletek (például a beállítások mentése) és az
  iPhone-os változat tesztelése

Licenc: [AGPL-3.0](LICENSE.md)

Hibát találtál? Írj egy [hibajegyet](https://github.com/Pacuka/tinta/issues).
