import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../services/local_db.dart';

class ThemeCubit extends Cubit<ThemeMode> {
  ThemeCubit() : super(ThemeMode.light);
  Future<void> load() async {
    final value = await LocalDb.instance.getSetting('theme_mode');
    emit(value == 'dark' ? ThemeMode.dark : ThemeMode.light);
  }

  Future<void> toggle() async {
    final next = state == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
    await LocalDb.instance.saveSetting(
      'theme_mode',
      next == ThemeMode.dark ? 'dark' : 'light',
    );
    emit(next);
  }
}
