import 'package:flutter/material.dart';

import 'ui/screens/home_screen.dart';
import 'service/focus_service.dart';
import 'service/study_service.dart';

void main() {
  final studyService = StudyService();
  final focusService = FocusService(studyService: studyService);

  runApp(MyApp(studyService: studyService, focusService: focusService));
}

class MyApp extends StatelessWidget {
  final StudyService studyService;
  final FocusService focusService;

  const MyApp({
    super.key,
    required this.studyService,
    required this.focusService,
  });

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Study Focus',
      debugShowCheckedModeBanner: false,
      home: HomeScreen(
        studyService: studyService,
        focusService: focusService,
      ),
    );
  }
}
