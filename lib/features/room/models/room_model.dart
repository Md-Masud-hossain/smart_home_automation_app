class RoomModel {
  final String id;
  final String roomName;
  final String ownerId;
  final bool isOnline;
  final Map<String, bool> allowedUsers;
  final Map<String, bool> switches;

  RoomModel({
    required this.id,
    required this.roomName,
    required this.ownerId,
    required this.isOnline,
    required this.allowedUsers,
    required this.switches,
  });

  factory RoomModel.fromMap(String id, Map<dynamic, dynamic> map) {
    final rawSwitches = map['switches'] as Map<dynamic, dynamic>? ?? {};
    final rawAllowed = map['allowedUsers'] as Map<dynamic, dynamic>? ?? {};

    return RoomModel(
      id: id,
      roomName: map['roomName'] ?? 'Unnamed Room',
      ownerId: map['ownerId'] ?? '',
      isOnline: map['isOnline'] ?? false,
      allowedUsers: rawAllowed.map(
        (key, value) => MapEntry(key.toString(), value == true),
      ),
      switches: {
        'switch_1': rawSwitches['switch_1'] == true,
        'switch_2': rawSwitches['switch_2'] == true,
        'switch_3': rawSwitches['switch_3'] == true,
        'switch_4': rawSwitches['switch_4'] == true,
      },
    );
  }
}
