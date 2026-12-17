import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import '../models/room_model.dart';

class RoomCubit extends Cubit<List<RoomModel>> {
  final DatabaseReference _roomsRef = FirebaseDatabase.instance.ref('rooms');
  StreamSubscription<DatabaseEvent>? _subscription;
  StreamSubscription<User?>? _authSubscription;
  bool isLoading = true;

  RoomCubit() : super([]) {
    // ইউজার লগইন/লগআউট হলে অটোমেটিক রুম লিসেনিং শুরু বা বন্ধ করবে
    _authSubscription = FirebaseAuth.instance.authStateChanges().listen((user) {
      if (user != null) {
        listenToRooms();
      } else {
        _subscription?.cancel();
        isLoading = false;
        emit([]);
      }
    });
  }

  void listenToRooms() {
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) {
      isLoading = false;
      emit([]);
      return;
    }

    isLoading = true;
    emit(List.from(state));

    _subscription?.cancel();
    _subscription = _roomsRef.onValue.listen(
      (event) {
        isLoading = false;
        final data = event.snapshot.value as Map<dynamic, dynamic>?;
        if (data == null) {
          emit([]);
          return;
        }

        final List<RoomModel> userRooms = [];
        data.forEach((key, value) {
          if (value is Map<dynamic, dynamic> && value.containsKey('roomName')) {
            final room = RoomModel.fromMap(key.toString(), value);
            if (room.ownerId == currentUser.uid ||
                room.allowedUsers[currentUser.uid] == true) {
              userRooms.add(room);
            }
          }
        });

        emit(userRooms);
      },
      onError: (error) {
        isLoading = false;
        debugPrint('Listen rooms error: $error');
        emit([]);
      },
    );
  }

  Future<void> createRoom(String roomName) async {
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null || roomName.trim().isEmpty) return;

    try {
      final newRoomRef = _roomsRef.push();
      await newRoomRef.set({
        'roomName': roomName.trim(),
        'ownerId': currentUser.uid,
        'isOnline': false,
        'allowedUsers': {currentUser.uid: true},
        'switches': {
          'switch_1': false,
          'switch_2': false,
          'switch_3': false,
          'switch_4': false,
        },
      });
    } catch (e) {
      debugPrint('Create room error: $e');
    }
  }

  Future<void> toggleSwitch(
    String roomId,
    String switchKey,
    bool currentValue,
  ) async {
    try {
      await _roomsRef.child('$roomId/switches').update({
        switchKey: !currentValue,
      });
    } catch (e) {
      debugPrint('Switch error: $e');
    }
  }

  Future<String?> addAllowedUserByEmail(String roomId, String email) async {
    final cleanEmail = email.trim().toLowerCase();
    if (cleanEmail.isEmpty) return 'Please enter an email';

    try {
      final snapshot = await FirebaseDatabase.instance
          .ref('users')
          .orderByChild('email')
          .equalTo(cleanEmail)
          .get();

      if (!snapshot.exists || snapshot.value == null) {
        return 'No user found with this Gmail';
      }

      final data = snapshot.value as Map<dynamic, dynamic>;
      final targetUid = data.keys.first.toString();

      await _roomsRef.child('$roomId/allowedUsers').update({targetUid: true});
      return null;
    } catch (e) {
      return 'Error: $e';
    }
  }

  Future<void> removeAllowedUser(String roomId, String userUid) async {
    try {
      await _roomsRef.child('$roomId/allowedUsers/$userUid').remove();
    } catch (e) {
      debugPrint('Remove user error: $e');
    }
  }

  @override
  Future<void> close() {
    _subscription?.cancel();
    _authSubscription?.cancel();
    return super.close();
  }
}
