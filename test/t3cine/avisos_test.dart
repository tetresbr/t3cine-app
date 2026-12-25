import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moonfin/ui/widgets/floating_notification.dart';

void main() {
  testWidgets('o aviso tem uma barra de tempo que se esvazia e desaparece com ele', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: SizedBox()));
    FloatingNotification.show(tester.element(find.byType(SizedBox)), 'Pronto', 'corpo', null);
    await tester.pump();
    double barra() => tester.widget<LinearProgressIndicator>(find.byType(LinearProgressIndicator)).value!;
    final antes = barra();
    await tester.pump(FloatingNotification.displayDuration ~/ 2);
    expect(barra(), lessThan(antes));
    expect(barra(), closeTo(.5, .1));
    await tester.pumpAndSettle(const Duration(seconds: 1));
    expect(find.text('Pronto'), findsNothing);
  });
}
