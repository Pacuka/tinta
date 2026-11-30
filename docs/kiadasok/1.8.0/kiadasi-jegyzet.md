# Tinta 1.8.0 – a nagy frissítés

## Új
- **Jegyhatás:** a tárgy oldalán és a jegy ablakában is látod, mennyit mozdított az átlagodon egy-egy jegy.
- **Célátlag-tervező:** kitűzöd a célt, és megmutatja, milyen jegyek kellenek hozzá.
- **Bukásfigyelő:** a Tantárgyak fülön szól, ha valamelyik tárgyból bukásra állsz.
- **Összátlag-kalkulátor** a Tantárgyak fülön, és **jegyeloszlás** a tárgy oldalán.
- **Ünnepi és születésnapi appikonok** (Android), és **ikonválasztó** a Beállításokban.
- **Óra (Wear OS):** animációk – a Tinta-kör simán halad, óraváltáskor áttűnés, a jegyek bepattannak.
- **iPhone: Folyamatos frissítés (elvileg működik):** a Beállításokban, a Live Activity alatt bekapcsolható. Ilyenkor a kártya magától vált a következő órára, de jobban meríti az akkumulátort. Alapból ki van kapcsolva, és az utolsó óra után magától leáll.
- **Tinta-számlap (tesztelés alatt):** külön telepíthető számlap az órára (Wear OS 5 vagy újabb). Körben a Tinta-kör, középen a tantárgy, a terem és a hátralévő idő; mutatós és digitális változat. Emulátoron kipróbáltuk, igazi órán még kevesen – ha valami nem stimmel, szólj! Telepítés: [wear-os.md](../../../wear-os.md), 5. lépés.

## Javítások
- A fogadóórák újra betöltődnek.
- A lezárt igazolások újra rendesen látszanak (dátummal, időrendben).
- Átlagkalkulátor: látod, milyen jegyeket adtál hozzá, egyforma jegyek összevonva (pl. „2 3×”), egy koppintással kivehetők, kuka ikonnal mind.
- Az osztályátlag csak a tárgy oldalán jelenik meg, felirattal.
- Kijelentkezéskor nem jön elő hibaképernyő.
- iPhone: nem kér újra belépést, ha a telefon le volt zárva, amikor a Tinta a háttérben frissített (elvileg javítva).
- iPhone: a Live Activity szövege sötét témaszínnel is olvasható, a téma színe már csak az ikonon van (elvileg javítva).
- iPhone: nagyobb feliratok és gombok, Apple-stílusú kapcsolók és ablakok, oldalra húzással vissza lehet lépni, a frissítés az AltStore-ban megy, és a Dynamic Island semmit nem küld szerverre.

## Figyelem
- A frissítés után a kezdőképernyőről egyes telefonokon egyszer eltűnhet a Tinta ikonja – ilyenkor tedd vissza.
- Ikonváltáskor az app egyszer újraindul.
- A számlapot a telefonos frissítő még nem küldi át az órára: első telepítéshez és frissítéshez `adb install tinta-szamlap-1.8.0.apk`.

## Böngészőbővítmény 0.9.7
- Telefonos Firefoxban is működik: teljes szélességű elrendezés, alul lebegő ikonsáv.
- Lejjebb görgetve sem fehér a háttér; a KRÉTA csíkozott sorai (pl. ösztöndíj ablak) és a felugró ablakok bezáró X-e is látszik.
