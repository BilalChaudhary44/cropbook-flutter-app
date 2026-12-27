import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:cropbook/core/utils/leaf_analyzer.dart';
import 'package:cropbook/core/utils/scan_store.dart';
import 'package:cropbook/features/leaf_scan/leaf_scan_screen.dart';
import 'package:cropbook/features/leaf_scan/scan_history_screen.dart';
import 'package:cropbook/features/leaf_scan/scan_result_screen.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({'logged_in_phone': '3001234567'});
    LeafAnalyzer.model = null;
  });

  testWidgets('Scan screen shows the hero and empty state', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: LeafScanScreen()));
    await tester.pumpAndSettle();

    expect(find.text('AI Leaf Scan'), findsWidgets);
    expect(find.text('Take a photo'), findsOneWidget);
    expect(find.text('Choose from gallery'), findsOneWidget);
    expect(find.text('No leaf scans yet.'), findsOneWidget);
  });

  testWidgets('Scan screen lists a saved scan', (tester) async {
    await ScanStore.add(
      imagePath: '',
      diseaseKey: 'rust',
      confidence: 0.66,
      severity: 'moderate',
      fieldName: 'North Field',
    );

    await tester.pumpWidget(const MaterialApp(home: LeafScanScreen()));
    await tester.pumpAndSettle();

    expect(find.text('Rust'), findsOneWidget);
    expect(find.text('Total scans'), findsOneWidget);
  });

  testWidgets('History screen shows the empty state', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: ScanHistoryScreen()));
    await tester.pumpAndSettle();

    expect(find.text('Scan history'), findsOneWidget);
    expect(find.text('No leaf scans yet.'), findsOneWidget);
  });

  testWidgets('Result screen renders a saved diagnosis', (tester) async {
    tester.view.physicalSize = const Size(1000, 3000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final record = ScanRecord(
      id: '1',
      imagePath: '',
      diseaseKey: 'blight',
      confidence: 0.84,
      severity: 'high',
      fieldName: 'East',
      date: DateTime(2026, 5, 2),
    );

    await tester.pumpWidget(
      MaterialApp(home: ScanResultScreen(record: record)),
    );
    await tester.pumpAndSettle();

    expect(find.text('Blight'), findsOneWidget);
    expect(find.text('Confidence'), findsOneWidget);
    expect(find.text('What to do'), findsOneWidget);
    expect(find.text('Scan saved to history'), findsOneWidget);
  });
}
