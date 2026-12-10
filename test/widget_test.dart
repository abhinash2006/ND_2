import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:neerdrishtiy/main.dart';
import 'package:neerdrishtiy/models/qc_models.dart';
import 'package:neerdrishtiy/services/jetson_api_service.dart';

void main() {
  testWidgets('App launches to 1-tap Jetson ConnectionScreen', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const NeerDrishtiyApp());

    expect(find.text('NeerDrishtiy'), findsOneWidget);
    expect(find.text('Connect to Jetson'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
  });

  test('JetsonApiService uses default Jetson URL and exposes 3 options', () {
    final api = JetsonApiService();
    expect(api.baseUrl, 'http://172.77.0.195:8000');
    expect(AnalysisOption.values.length, 3);
    expect(AnalysisOption.ectds.apiKey, 'ectds');
    expect(AnalysisOption.fluorescence.apiKey, 'fluorescence');
    expect(AnalysisOption.turbidity.apiKey, 'turbidity');
  });
}
