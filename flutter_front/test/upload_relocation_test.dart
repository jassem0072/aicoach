import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pitch_sense/screens/coach_screen.dart';
import 'package:pitch_sense/screens/upload_video_dialog.dart';
import 'package:pitch_sense/config/colors.dart';

const double phoneW = 390.0;
const double phoneH = 844.0;

void main() {
  testWidgets('upload video UI relocated: dialog works, Coach has no UPLOAD',
      (tester) async {
    tester.view.physicalSize = const Size(phoneW * 2, phoneH * 2);
    tester.view.devicePixelRatio = 2.0;

    // 1) The shared UploadVideoDialog (the relocated upload UI) renders and
    //    exposes the title + Choose & Upload action.
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData.dark(),
        home: MediaQuery(
          data: const MediaQueryData(size: Size(phoneW, phoneH), devicePixelRatio: 2.0),
          child: Scaffold(
            backgroundColor: KineticNoirColors.background,
            body: const UploadVideoDialog(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle(const Duration(milliseconds: 200));
    expect(find.text('Upload Match Video'), findsOneWidget,
        reason: 'Upload dialog title present');
    expect(find.text('Choose & Upload'), findsOneWidget,
        reason: 'Upload dialog action present');
    expect(find.text('Title'), findsWidgets, reason: 'Upload dialog has title field');

    // 2) Coach screen must no longer show an UPLOAD button.
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData.dark(),
        home: MediaQuery(
          data: const MediaQueryData(size: Size(phoneW, phoneH), devicePixelRatio: 2.0),
          child: Scaffold(
            backgroundColor: KineticNoirColors.background,
            body: const CoachBody(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle(const Duration(milliseconds: 300));
    expect(find.widgetWithText(ElevatedButton, 'UPLOAD'), findsNothing,
        reason: 'Coach no longer has an upload button');
    expect(find.text('MATCH VIDEOS'), findsNothing,
        reason: 'Coach no longer shows the video list');

    print('UPLOAD_RELOCATED ok');
  });
}
