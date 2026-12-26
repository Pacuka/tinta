import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:folio/models/settings.dart';
import 'package:folio/theme/colors/colors.dart';
import 'package:folio/ui/widgets/grade/grade_tile.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets('a percentage is not coloured as a mark', (tester) async {
    final settings = SettingsProvider.defaultSettings();
    late BuildContext context;
    await tester.pumpWidget(ChangeNotifierProvider<SettingsProvider>.value(
      value: settings,
      child: MaterialApp(home: Builder(builder: (c) {
        context = c;
        return const SizedBox();
      })),
    ));
    Color of(num v) => gradeColor(context: context, value: v);
    for (final percent in [20, 40, 87, 100]) {
      expect(of(percent), AppColors.of(context).text);
    }
    expect(of(5), settings.gradeColors[4]);
    expect(of(5.0000001), settings.gradeColors[4]);
    expect(of(1), settings.gradeColors[0]);
  });
}
