import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class ConnectivityCubit extends Cubit<bool> {
  ConnectivityCubit() : super(true) {
    _subscription = Connectivity().onConnectivityChanged.listen(
      (r) => emit(r.any((v) => v != ConnectivityResult.none)),
    );
  }
  late final StreamSubscription<List<ConnectivityResult>> _subscription;
  @override
  Future<void> close() async {
    await _subscription.cancel();
    await super.close();
  }
}
