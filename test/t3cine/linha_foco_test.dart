import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moonfin/ui/widgets/focus/hub_focus_memory.dart';
import 'package:moonfin/ui/widgets/focus/locked_focus_row.dart';

void main() {
  late FocusNode node;
  final rowKey = GlobalKey<LockedFocusRowState<String>>();

  setUp(() {
    node = FocusNode();
    HubFocusMemory.clearAll();
  });
  tearDown(() => node.dispose());

  Widget row(List<String> items) => MaterialApp(
    home: LockedFocusRow<String>(
      key: rowKey,
      items: items,
      itemKey: (item, _) => item,
      hubKey: 'row',
      itemExtent: 40,
      itemSpacing: 0,
      height: 40,
      focusNode: node,
      itemBuilder: (context, item, index, isFocused) => SizedBox(width: 40, child: Text(item)),
    ),
  );

  final antes = [for (var i = 0; i < 30; i++) 'e$i'];

  testWidgets('entra uma novidade à frente: o foco fica no mesmo cartão', (tester) async {
    await tester.pumpWidget(row(antes));
    rowKey.currentState!.requestFocusAt(3);
    await tester.pumpAndSettle();
    await tester.pumpWidget(row(['nova', ...antes]));
    await tester.pumpAndSettle();
    expect(rowKey.currentState!.focusedIndex, 4);
    expect(HubFocusMemory.getForHub('row', 31), 4);
    expect(tester.state<ScrollableState>(find.byType(Scrollable)).position.pixels, 160);
  });

  testWidgets('no início da linha o foco passa para a novidade, que assim se vê', (tester) async {
    await tester.pumpWidget(row(antes));
    node.requestFocus();
    await tester.pumpAndSettle();
    await tester.pumpWidget(row(['nova', ...antes]));
    await tester.pumpAndSettle();
    expect(rowKey.currentState!.focusedIndex, 0);
    expect(tester.state<ScrollableState>(find.byType(Scrollable)).position.pixels, 0);
  });
}
