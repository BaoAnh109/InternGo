import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:interngo_mobile/features/interviews/interview_screens.dart';

void main() {
  testWidgets('OTHER interview reason enables confirmation after detail', (
    tester,
  ) async {
    (String, String?)? result;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => FilledButton(
              onPressed: () async {
                result = await showInterviewReasonDialog(
                  context,
                  title: 'Hủy phỏng vấn',
                  codes: const {
                    'SCHEDULE_CONFLICT': 'Trùng lịch',
                    'PERSONAL_REASON': 'Lý do cá nhân',
                    'TECHNICAL_ISSUE': 'Sự cố kỹ thuật',
                    'OTHER': 'Lý do khác',
                  },
                  detailForOther: true,
                );
              },
              child: const Text('Mở hộp thoại'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Mở hộp thoại'));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.byType(DropdownButtonFormField<String>));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.text('Lý do khác').last);
    await tester.pump(const Duration(milliseconds: 400));
    await tester.enterText(find.byType(TextField), 'Slot already started');
    await tester.pump(const Duration(milliseconds: 100));

    final confirm = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, 'Xác nhận'),
    );
    expect(confirm.onPressed, isNotNull);

    await tester.tap(find.widgetWithText(FilledButton, 'Xác nhận'));
    await tester.pump(const Duration(milliseconds: 400));
    expect(result, ('OTHER', 'Slot already started'));
  });
}
