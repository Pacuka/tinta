# Jegyhatás – tervezet (2026-11-24, jóváhagyva)

## Miért
Minden jegynél lássa a diák, mennyivel mozdította el a tantárgy átlagát. Ez a Tinta Napló egyik fő előnye; nálunk is legyen meg, olcsón.

## Mit
- **Tantárgy oldala (jegylista):** minden számszerű jegy mellett „+0,21” / „−0,15”, zöld/piros, a dátum mellett. 0-hoz közeli (|Δ| < 0,005) = „±0,00”, semleges színnel.
- **Jegy felugró ablaka (GradeView):** „Hatás az átlagra: +0,21 (3,85 → 4,06)”.
- Főoldal, új jegyek, értesítések: NEM változnak.

## Számolás
- Az adott tárgy jegyei időrendben (date, azonos napon createdAt/id szerint stabilan), csak azok, amiket az átlag is számol (AverageHelper.averageEvals szabályai: számszerű, súly > 0, nem félévi/év végi).
- Δ = átlag(jegyek a jeggyel együtt) − átlag(jegyek előtte). Az első jegynél nincs előző átlag → nem írunk ki semmit.
- Kizárva: szöveges/szorgalom-magatartás, 0%-os súly, félévi/év végi jegy, szellemjegy (ghost).
- A számolás tiszta függvény (helper), egységtesztelve.

## Megközelítések
- A) csak lista, B) csak felugró ablak, C) mindkettő → **C** (a felhasználó választotta).
- A Δ számolása: tárgyanként egyszer, map-be (gradeId → Δ), nem jegyenként újraszámolva.

## A buildelőre bízva
Pontos elhelyezés/betűméret a meglévő stílushoz igazítva; tesztelés a tinta-elemzes emulátoron, kamu/demo módban.
