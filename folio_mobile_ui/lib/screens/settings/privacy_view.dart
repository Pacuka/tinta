import 'package:folio/ui/tinta_scroll_physics.dart';
import 'package:flutter/material.dart';
import 'package:folio/theme/glass.dart';
import 'package:folio_mobile_ui/common/tinta_dialog.dart';
import 'package:flutter_custom_tabs/flutter_custom_tabs.dart';
import 'package:flutter_linkify/flutter_linkify.dart';
import 'settings_screen.i18n.dart';

class PrivacyView extends StatelessWidget {
  const PrivacyView({super.key});

  static void show(BuildContext context) => showDialog(
      context: context,
      builder: (context) => const PrivacyView(),
      barrierDismissible: true);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 100.0, horizontal: 32.0),
      child: _surface(
        context,
        Padding(
          padding: const EdgeInsets.all(12.0),
          child: ListView(
            physics: const TintaScrollPhysics(),
            children: [
              Padding(
                padding: const EdgeInsets.all(8.0),
                child: Text("privacy".i18n),
              ),
              SelectableLinkify(
                // flutter_linkify passes a null builder through and that hides
                // the Copy menu; give SelectableText its usual one back.
                contextMenuBuilder: (context, state) =>
                    AdaptiveTextSelectionToolbar.editableText(
                        editableTextState: state),
                text: """
  • A Tinta (továbbiakban: „alkalmazás”) egy nem hivatalos, nyílt forráskódú mobilos kliensalkalmazás, segítségével a KRÉTA rendszeréből letöltheted és felhasználóbarát módon megjelenítheted az adataidat. Tanulmányi adataid csak közvetlenül az alkalmazás és a KRÉTA szerverei között közlekednek, titkosított kapcsolaton keresztül.

  • A Tinta fejlesztője, valamint az alkalmazás a tanulmányi és személyes adataidat semmilyen célból és semmilyen körülmények között nem másolja, nem tárolja és harmadik félnek nem továbbítja. Ezeket az Educational Development Informatikai Zrt. kezeli, az adatkezeléssel kapcsolatos tájékoztatójukat itt találod: https://tudasbazis.ekreta.hu/pages/viewpage.action?pageId=4065038

  • Azok törlésével vagy módosításával kapcsolatban keresd az osztályfőnöködet vagy az iskolád rendszergazdáját.

  • Az alkalmazás nem gyűjt használati statisztikát és magától nem küld hibajelentést. A bejelentkezési adatok nem kerülnek a telefon felhőmentésébe.

  • Ha bekapcsolod az „Órarend a telefon naptárában” funkciót, az óráid egy külön „Tinta órarend” naptárba kerülnek. Androidon ez csak a telefonon van, iPhone-on bekerülhet az iCloud-naptárba. A telefon naptárát más, naptár-engedéllyel rendelkező alkalmazások is olvashatják.

  • Más szerverhez csak akkor fordul, ha te kéred: témák megosztásához és letöltéséhez a Firka szerveréhez (api.firka.app), másik betűtípus választásakor a Google Fonts-hoz.

  • Az alkalmazás minden indításakor a GitHub API segítségével ellenőrzi, hogy elérhető-e új verzió (github.com/Pacuka/tinta), és kérésre innen letölti a frissítést.

  • Indításkor innen tölti le a Tinta híreit is (news.json). Ilyenkor semmilyen adatot nem küld el, csak letölti a fájlt.

  • Részletes adatvédelmi tájékoztató: https://tinta.pacuka.hu/adatvedelem.html

  • Kérdés vagy hiba esetén nyiss egy bejegyzést (issue-t) itt: https://github.com/Pacuka/tinta/issues

  • A Tinta a Folio (Zan1456), a Firka és a Filc nyílt forráskódú munkájára épül, AGPL-3.0 licenc alatt.
""",
                onOpen: (link) => launchUrl(
                  Uri.parse(link.url),
                  customTabsOptions: CustomTabsOptions(
                    showTitle: true,
                    colorSchemes: CustomTabsColorSchemes(
                      defaultPrams: CustomTabsColorSchemeParams(
                        toolbarColor: Theme.of(context).scaffoldBackgroundColor,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Üveg: the shared dialog glass; other themes: the old solid card.
  static Widget _surface(BuildContext context, Widget child) =>
      isGlassTheme(context)
          ? TintaDialogGlass(
              radius: 12.0,
              child: Material(type: MaterialType.transparency, child: child))
          : Material(borderRadius: BorderRadius.circular(12.0), child: child);
}
