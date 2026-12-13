# Hírek az appban (`hirek.json`)

A Tinta indításkor letölti a repó gyökerében lévő `hirek.json` fájlt
(`https://raw.githubusercontent.com/Pacuka/tinta/main/hirek.json`), és az első
olyan hírt, amelyet a felhasználó még nem látott, felugró ablakban megmutatja.
Minden hír egyszer jelenik meg. Az app csak letölti a fájlt, semmit nem küld
vissza.

## Egy hír

```json
[
  {
    "id": "2026-12-karacsony",
    "title": "Boldog karácsonyt!",
    "content": "A téli szünetben is működik az app. Jó pihenést!",
    "link": "https://tintaapp.hu",
    "open_label": "Megnyitás",
    "platform": "all",
    "expire_date": "2027-01-05",
    "emergency": false
  }
]
```

| Mező | Kötelező | Mit jelent |
|------|----------|------------|
| `id` | igen | Egyedi azonosító. Ha egyszer kiment, ne változtasd meg, különben újra megjelenik. |
| `title` | igen | Cím. |
| `content` | igen | Szöveg; a benne lévő linkekre lehet koppintani. |
| `expire_date` | igen | Eddig a napig jelenik meg (ÉÉÉÉ-HH-NN). Ha hiányzik, a hír nem jelenik meg. |
| `platform` | nem | `all` (alapértelmezett), `android` vagy `ios`. |
| `app_versions` | nem | Csak ezeknél a verzióknál jelenik meg, pl. `["1.8.2"]`. |
| `link`, `open_label` | nem | Gomb, amely megnyitja a linket. |
| `emergency` | nem | `true`: akkor is megjelenik, ha valaki kikapcsolta a híreket. Csak nagy bajnál (pl. biztonsági hiba). |

A régebbi híreket nem kell törölni, a lejárt hírek nem jelennek meg.
A GitHub a fájlt néhány percig gyorsítótárazza, ezért a módosítás kis késéssel ér el a felhasználókhoz.
