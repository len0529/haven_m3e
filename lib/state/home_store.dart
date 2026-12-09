import 'dart:math' as math;

import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/tr.dart';

enum DeviceKind {
  light('燈光', 'Lights', M3EIcons.lightbulb),
  climate('空調', 'Climate', M3EIcons.ac_unit),
  security('安全', 'Security', M3EIcons.lock),
  media('影音', 'Media', M3EIcons.speaker);

  const DeviceKind(this.label, this.labelEn, this.icon);
  final String label;
  final String labelEn;
  final IconData icon;
}

enum ClimateMode {
  cool('冷氣', 'Cool', M3EIcons.ac_unit),
  heat('暖氣', 'Heat', M3EIcons.local_fire_department),
  dry('除濕', 'Dry', M3EIcons.water_drop),
  auto('自動', 'Auto', M3EIcons.autorenew);

  const ClimateMode(this.label, this.labelEn, this.icon);
  final String label;
  final String labelEn;
  final IconData icon;
}

/// Colour family for a room illustration: the theme's primary / secondary / tertiary groups.
enum RoomTone { primary, secondary, tertiary }

class Room {
  const Room({
    required this.id,
    required this.name,
    required this.icon,
    required this.tone,
    required this.backdrop,
    required this.badge,
    required this.accent,
  });

  final String id;
  final String name;
  final IconData icon;
  final RoomTone tone;

  /// The illustration's three M3E shapes: large backdrop, badge holding the icon, small accent.
  final M3EShapeKind backdrop;
  final M3EShapeKind badge;
  final M3EShapeKind accent;
}

class Device {
  Device({
    required this.id,
    required this.name,
    required this.kind,
    required this.roomId,
    required this.icon,
    this.on = false,
    this.level = 0.6,
    this.watts = 10,
  });

  final String id;
  final String name;
  final DeviceKind kind;
  final String roomId;
  final IconData icon;
  bool on;

  /// 0–1: brightness / volume / fan speed.
  double level;

  /// 0 warm, 1 natural, 2 cool.
  int colorTemp = 1;

  /// Climate swing: 0 fixed, 1 vertical, 2 horizontal, 3 3D.
  int swing = 1;
  final double watts;

  Bi get status {
    if (!on) return kind == DeviceKind.security ? (zh: '已解鎖', en: 'Unlocked') : (zh: '關閉', en: 'Off');
    final int pct = (level * 100).round();
    final int fan = (level * 4).round().clamp(1, 4);
    return switch (kind) {
      DeviceKind.light => (zh: '亮度 $pct%', en: 'Brightness $pct%'),
      DeviceKind.climate => (zh: '風速 $fan 段', en: 'Fan $fan'),
      DeviceKind.security => (zh: '已上鎖', en: 'Locked'),
      DeviceKind.media => (zh: '音量 $pct', en: 'Volume $pct'),
    };
  }
}

class Scene {
  Scene({
    required this.name,
    required this.icon,
    required this.time,
    required this.days,
    this.enabled = true,
    required this.deviceIds,
    required this.turnOn,
  });

  String name;
  final IconData icon;
  M3ETime time;
  Set<int> days; // 0 = Monday … 6 = Sunday
  bool enabled;
  final Set<String> deviceIds;
  final bool turnOn;
}

class ActivityEvent {
  ActivityEvent({
    required this.title,
    required this.detail,
    required this.icon,
    required this.minutesAgo,
    this.unread = true,
  });

  final Bi title;
  final Bi detail;
  final IconData icon;
  final int minutesAgo;
  bool unread;

  Bi get ago {
    if (minutesAgo < 1) return (zh: '剛剛', en: 'Just now');
    if (minutesAgo < 60) return (zh: '$minutesAgo 分鐘前', en: '$minutesAgo min ago');
    return (zh: '${minutesAgo ~/ 60} 小時前', en: '${minutesAgo ~/ 60} h ago');
  }
}

/// Demo smart-home state, all in memory.
class HomeStore extends ChangeNotifier {
  HomeStore() {
    _seedData();
  }

  final List<Room> rooms = const <Room>[
    Room(
      id: 'living',
      name: '客廳',
      icon: M3EIcons.weekend,
      tone: RoomTone.primary,
      backdrop: M3EShapeKind.cookie12Sided,
      badge: M3EShapeKind.softBurst,
      accent: M3EShapeKind.circle,
    ),
    Room(
      id: 'bed',
      name: '主臥',
      icon: M3EIcons.bed,
      tone: RoomTone.tertiary,
      backdrop: M3EShapeKind.puffy,
      badge: M3EShapeKind.cookie6Sided,
      accent: M3EShapeKind.pill,
    ),
    Room(
      id: 'kitchen',
      name: '廚房',
      icon: M3EIcons.kitchen,
      tone: RoomTone.secondary,
      backdrop: M3EShapeKind.clover8Leaf,
      badge: M3EShapeKind.sunny,
      accent: M3EShapeKind.diamond,
    ),
    Room(
      id: 'bath',
      name: '浴室',
      icon: M3EIcons.bathtub,
      tone: RoomTone.primary,
      backdrop: M3EShapeKind.flower,
      badge: M3EShapeKind.cookie9Sided,
      accent: M3EShapeKind.oval,
    ),
    Room(
      id: 'garage',
      name: '車庫',
      icon: M3EIcons.garage,
      tone: RoomTone.secondary,
      backdrop: M3EShapeKind.boom,
      badge: M3EShapeKind.gem,
      accent: M3EShapeKind.arch,
    ),
  ];

  final List<Device> devices = <Device>[];
  final List<Scene> scenes = <Scene>[];
  final List<ActivityEvent> events = <ActivityEvent>[];

  double targetTemp = 24;
  double indoorTemp = 26.4;
  ClimateMode climateMode = ClimateMode.cool;
  double monthlyBudget = 320; // kWh
  bool ecoMode = false;

  /// Away mode: the nav indicator and FAB switch to the secondary tone. Turning any device on ends it.
  bool away = false;

  void _seedData() {
    devices.addAll(<Device>[
      Device(
        id: 'l1',
        name: '主燈',
        kind: DeviceKind.light,
        roomId: 'living',
        icon: M3EIcons.light,
        on: true,
        level: 0.8,
        watts: 24,
      ),
      Device(
        id: 'l2',
        name: '落地燈',
        kind: DeviceKind.light,
        roomId: 'living',
        icon: M3EIcons.emoji_objects,
        level: 0.4,
        watts: 12,
      ),
      Device(
        id: 'a1',
        name: '客廳冷氣',
        kind: DeviceKind.climate,
        roomId: 'living',
        icon: M3EIcons.ac_unit,
        on: true,
        level: 0.5,
        watts: 900,
      ),
      Device(
        id: 'm1',
        name: '環繞音響',
        kind: DeviceKind.media,
        roomId: 'living',
        icon: M3EIcons.speaker,
        level: 0.35,
        watts: 60,
      ),
      Device(
        id: 'm2',
        name: '電視',
        kind: DeviceKind.media,
        roomId: 'living',
        icon: M3EIcons.tv,
        on: true,
        level: 0.2,
        watts: 120,
      ),
      Device(
        id: 'l3',
        name: '床頭燈',
        kind: DeviceKind.light,
        roomId: 'bed',
        icon: M3EIcons.nightlight,
        on: true,
        level: 0.25,
        watts: 6,
      ),
      Device(
        id: 'a2',
        name: '臥室冷氣',
        kind: DeviceKind.climate,
        roomId: 'bed',
        icon: M3EIcons.ac_unit,
        level: 0.3,
        watts: 700,
      ),
      Device(id: 'b1', name: '電動窗簾', kind: DeviceKind.light, roomId: 'bed', icon: M3EIcons.blinds, level: 1, watts: 30),
      Device(
        id: 'l4',
        name: '吧台吊燈',
        kind: DeviceKind.light,
        roomId: 'kitchen',
        icon: M3EIcons.light,
        on: true,
        level: 0.9,
        watts: 18,
      ),
      Device(
        id: 'k1',
        name: '抽油煙機',
        kind: DeviceKind.climate,
        roomId: 'kitchen',
        icon: M3EIcons.air,
        level: 0.5,
        watts: 180,
      ),
      Device(
        id: 'l5',
        name: '鏡前燈',
        kind: DeviceKind.light,
        roomId: 'bath',
        icon: M3EIcons.light,
        level: 0.7,
        watts: 10,
      ),
      Device(
        id: 'h1',
        name: '暖風機',
        kind: DeviceKind.climate,
        roomId: 'bath',
        icon: M3EIcons.heat_pump,
        level: 0.5,
        watts: 1200,
      ),
      Device(
        id: 's1',
        name: '車庫門鎖',
        kind: DeviceKind.security,
        roomId: 'garage',
        icon: M3EIcons.garage,
        on: true,
        watts: 4,
      ),
      Device(
        id: 's2',
        name: '監視器',
        kind: DeviceKind.security,
        roomId: 'garage',
        icon: M3EIcons.videocam,
        on: true,
        watts: 8,
      ),
      Device(
        id: 's3',
        name: '大門鎖',
        kind: DeviceKind.security,
        roomId: 'living',
        icon: M3EIcons.door_front_door,
        on: true,
        watts: 4,
      ),
    ]);

    scenes.addAll(<Scene>[
      Scene(
        name: '起床',
        icon: M3EIcons.wb_sunny,
        time: const M3ETime(hour: 7, minute: 0),
        days: <int>{0, 1, 2, 3, 4},
        deviceIds: <String>{'l3', 'b1', 'l4'},
        turnOn: true,
      ),
      Scene(
        name: '出門',
        icon: M3EIcons.directions_walk,
        time: const M3ETime(hour: 8, minute: 30),
        days: <int>{0, 1, 2, 3, 4},
        deviceIds: <String>{'l1', 'l2', 'a1', 'm2', 'l4'},
        turnOn: false,
      ),
      Scene(
        name: '回家',
        icon: M3EIcons.home,
        time: const M3ETime(hour: 18, minute: 45),
        days: <int>{0, 1, 2, 3, 4, 5, 6},
        deviceIds: <String>{'l1', 'a1', 'm1'},
        turnOn: true,
      ),
      Scene(
        name: '電影之夜',
        icon: M3EIcons.movie,
        time: const M3ETime(hour: 21, minute: 0),
        days: <int>{4, 5},
        enabled: false,
        deviceIds: <String>{'m1', 'm2', 'l2'},
        turnOn: true,
      ),
      Scene(
        name: '晚安',
        icon: M3EIcons.bedtime,
        time: const M3ETime(hour: 23, minute: 30),
        days: <int>{0, 1, 2, 3, 4, 5, 6},
        deviceIds: <String>{'l1', 'l2', 'l4', 'm1', 'm2'},
        turnOn: false,
      ),
    ]);

    events.addAll(<ActivityEvent>[
      ActivityEvent(
        title: (zh: '大門已上鎖', en: 'Front door locked'),
        detail: (zh: '由「回家」場景自動執行', en: 'Run by the “Arrive home” scene'),
        icon: M3EIcons.lock,
        minutesAgo: 3,
      ),
      ActivityEvent(
        title: (zh: '車庫偵測到移動', en: 'Motion in the garage'),
        detail: (zh: '監視器 · 已錄下 12 秒片段', en: 'Camera · 12 s clip saved'),
        icon: M3EIcons.videocam,
        minutesAgo: 12,
      ),
      ActivityEvent(
        title: (zh: '客廳溫度 26.4°C', en: 'Living room at 26.4°C'),
        detail: (zh: '高於目標 2.4°C，冷氣已加強', en: '2.4°C above target, AC boosted'),
        icon: M3EIcons.thermostat,
        minutesAgo: 25,
      ),
      ActivityEvent(
        title: (zh: '本月用電已達 68%', en: '68% of this month’s budget used'),
        detail: (zh: '預估月底超出預算 4%', en: 'On track to go 4% over'),
        icon: M3EIcons.bolt,
        minutesAgo: 47,
      ),
      ActivityEvent(
        title: (zh: '暖風機已關閉', en: 'Heater turned off'),
        detail: (zh: '連續運轉 30 分鐘自動斷電', en: 'Auto shut-off after 30 min'),
        icon: M3EIcons.heat_pump,
        minutesAgo: 95,
        unread: false,
      ),
      ActivityEvent(
        title: (zh: '韌體更新完成', en: 'Firmware updated'),
        detail: (zh: '環繞音響 v4.2.1', en: 'Surround sound v4.2.1'),
        icon: M3EIcons.system_update,
        minutesAgo: 180,
        unread: false,
      ),
      ActivityEvent(
        title: (zh: '「起床」場景已執行', en: '“Wake up” scene ran'),
        detail: (zh: '3 台裝置已開啟', en: '3 devices turned on'),
        icon: M3EIcons.wb_sunny,
        minutesAgo: 420,
        unread: false,
      ),
    ]);
  }

  // ───────── Queries ─────────
  List<Device> devicesIn(String roomId) => devices.where((Device d) => d.roomId == roomId).toList();
  int get activeCount => devices.where((Device d) => d.on && d.kind != DeviceKind.security).length;
  int get unreadCount => events.where((ActivityEvent e) => e.unread).length;
  double get liveWatts =>
      devices.where((Device d) => d.on).fold(0, (double s, Device d) => s + d.watts * (0.4 + d.level * 0.6));

  /// Estimated usage by category (kWh); [period] 0 today / 1 this week / 2 this month.
  Map<DeviceKind, double> usageBy(int period) {
    final double factor = <double>[1, 6.6, 27.5][period] * (ecoMode ? 0.82 : 1);
    final Map<DeviceKind, double> base = <DeviceKind, double>{
      DeviceKind.climate: 6.8,
      DeviceKind.light: 1.4,
      DeviceKind.media: 1.1,
      DeviceKind.security: 0.3,
    };
    return base.map((DeviceKind k, double v) => MapEntry<DeviceKind, double>(k, v * factor));
  }

  // ───────── Actions ─────────
  void toggle(Device d, [bool? value]) {
    d.on = value ?? !d.on;
    if (d.on && d.kind != DeviceKind.security) away = false;
    notifyListeners();
  }

  void setLevel(Device d, double level) {
    d.level = level;
    if (level > 0 && !d.on && d.kind != DeviceKind.security) {
      d.on = true;
      away = false;
    }
    notifyListeners();
  }

  void setColorTemp(Device d, int value) {
    d.colorTemp = value;
    notifyListeners();
  }

  void setSwing(Device d, int value) {
    d.swing = value;
    notifyListeners();
  }

  void setRoom(String roomId, bool on) {
    for (final Device d in devices) {
      if (d.roomId == roomId && d.kind != DeviceKind.security) d.on = on;
    }
    if (on) away = false;
    final String name = rooms.firstWhere((Room r) => r.id == roomId).name;
    _log(
      (zh: '$name已全部${on ? '開啟' : '關閉'}', en: '${enName(name)}: all ${on ? 'on' : 'off'}'),
      (zh: '從首頁房間主卡操作', en: 'From the room card on Home'),
      M3EIcons.power_settings_new,
    );
    notifyListeners();
  }

  void leaveHome() {
    for (final Device d in devices) {
      d.on = d.kind == DeviceKind.security;
    }
    away = true;
    _log(
      (zh: '離家模式已啟動', en: 'Away mode on'),
      (zh: '所有裝置關閉、門鎖與監視器開啟', en: 'Everything off, locks and camera on'),
      M3EIcons.directions_walk,
    );
    notifyListeners();
  }

  void allOff() {
    for (final Device d in devices) {
      if (d.kind != DeviceKind.security) d.on = false;
    }
    _log(
      (zh: '全部關閉', en: 'All off'),
      (zh: '已關閉所有燈光、空調與影音', en: 'Lights, climate and media turned off'),
      M3EIcons.power_settings_new,
    );
    notifyListeners();
  }

  /// Arrive home: ends away mode and runs the "回家" (Home) scene if there is one.
  void arriveHome() {
    away = false;
    final Scene? s = scenes.where((Scene x) => x.name == '回家').firstOrNull;
    if (s != null) {
      runScene(s);
      return;
    }
    _log((zh: '歡迎回家', en: 'Welcome home'), (zh: '離家模式已結束', en: 'Away mode ended'), M3EIcons.home);
    notifyListeners();
  }

  void setTarget(double value) {
    targetTemp = value.clamp(16, 30);
    notifyListeners();
  }

  void setClimateMode(ClimateMode mode) {
    climateMode = mode;
    notifyListeners();
  }

  void setBudget(double value) {
    monthlyBudget = value;
    notifyListeners();
  }

  void setEco(bool value) {
    ecoMode = value;
    notifyListeners();
  }

  void runScene(Scene scene) {
    for (final Device d in devices) {
      if (scene.deviceIds.contains(d.id)) d.on = scene.turnOn;
    }
    if (scene.turnOn) away = false;
    final int n = scene.deviceIds.length;
    _log(
      (zh: '「${scene.name}」場景已執行', en: '“${enName(scene.name)}” scene ran'),
      (zh: '$n 台裝置已${scene.turnOn ? '開啟' : '關閉'}', en: '$n devices turned ${scene.turnOn ? 'on' : 'off'}'),
      scene.icon,
    );
    notifyListeners();
  }

  void addScene(Scene scene) {
    scenes.add(scene);
    notifyListeners();
  }

  void removeScene(Scene scene) {
    scenes.remove(scene);
    notifyListeners();
  }

  void touch() => notifyListeners();

  void insertEvent(int index, ActivityEvent e) {
    events.insert(index.clamp(0, events.length), e);
    notifyListeners();
  }

  void removeEvents(Iterable<ActivityEvent> list) {
    final Set<ActivityEvent> s = list.toSet();
    events.removeWhere(s.contains);
    notifyListeners();
  }

  void markRead(Iterable<ActivityEvent> list) {
    for (final ActivityEvent e in list) {
      e.unread = false;
    }
    notifyListeners();
  }

  /// Pull to refresh: simulates syncing sensor data from the cloud.
  Future<void> refresh() async {
    await Future<void>.delayed(const Duration(milliseconds: 1400));
    final math.Random r = math.Random();
    indoorTemp = double.parse((targetTemp + 0.5 + r.nextDouble() * 2.5).toStringAsFixed(1));
    final int humidity = 55 + r.nextInt(15);
    _log(
      (zh: '感測器已同步', en: 'Sensors synced'),
      (zh: '室內 $indoorTemp°C · 濕度 $humidity%', en: 'Indoor $indoorTemp°C · Humidity $humidity%'),
      M3EIcons.sync,
    );
    notifyListeners();
  }

  void _log(Bi title, Bi detail, IconData icon) {
    events.insert(0, ActivityEvent(title: title, detail: detail, icon: icon, minutesAgo: 0));
  }
}

class HomeScope extends InheritedNotifier<HomeStore> {
  const HomeScope({super.key, required HomeStore store, required super.child}) : super(notifier: store);

  static HomeStore of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<HomeScope>()!.notifier!;
}
