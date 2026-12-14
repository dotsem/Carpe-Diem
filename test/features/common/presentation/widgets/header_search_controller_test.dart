import 'package:carpe_diem/features/common/presentation/widgets/header_search.dart';
import 'package:carpe_diem/features/common/presentation/widgets/header_search_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('HeaderSearchController', () {
    testWidgets('open focuses an already open bar without waiting for a frame', (
      tester,
    ) async {
      final search = HeaderSearchController();
      addTearDown(search.dispose);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: HeaderSearch(
              search: search,
              hintText: 'Search',
              onChanged: (_) {},
              onSubmitted: (_) {},
              onClose: search.close,
            ),
          ),
        ),
      );

      search.open();
      await tester.pump();
      expect(search.focus.hasPrimaryFocus, isTrue);

      // why: a mouse click elsewhere unfocuses the field but leaves the bar open
      search.focus.unfocus();
      await tester.pump();
      expect(search.isOpen, isTrue);
      expect(search.focus.hasFocus, isFalse);

      // why: no frame is pumped, like a key press that changes nothing on screen
      search.open();
      FocusManager.instance.applyFocusChangesIfNeeded();
      expect(search.focus.hasPrimaryFocus, isTrue);
    });
  });
}
