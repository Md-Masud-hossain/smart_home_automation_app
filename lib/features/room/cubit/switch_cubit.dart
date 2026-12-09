import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:firebase_database/firebase_database.dart';

class SwitchCubit extends Cubit<Map<String, bool>> {
  final DatabaseReference _roomRef = FirebaseDatabase.instance.ref(
    'rooms/room_1',
  );
  StreamSubscription<DatabaseEvent>? _subscription;

  SwitchCubit()
    : super({
        'room_1': false,
        'room_2': false,
        'room_3': false,
        'room_4': false,
      }) {
    _listenToSwitches();
  }

  void _listenToSwitches() {
    _subscription = _roomRef.onValue.listen((event) {
      final data = event.snapshot.value as Map<dynamic, dynamic>?;
      if (data != null) {
        emit({
          'room_1': data['room_1'] ?? false,
          'room_2': data['room_2'] ?? false,
          'room_3': data['room_3'] ?? false,
          'room_4': data['room_4'] ?? false,
        });
      }
    });
  }

  Future<void> toggleSwitch(String key, bool currentValue) async {
    await _roomRef.update({key: !currentValue});
  }

  @override
  Future<void> close() {
    _subscription?.cancel();
    return super.close();
  }
}
