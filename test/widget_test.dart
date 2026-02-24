import 'package:flutter_test/flutter_test.dart';

import 'package:rede_habit_frontend/main.dart';

void main() {
  testWidgets('renders auth screen title', (WidgetTester tester) async {
    await tester.pumpWidget(const RedeHabitApp(firebaseInitError: 'test'));
    expect(find.text('Rede Habit'), findsOneWidget);
  });
}
