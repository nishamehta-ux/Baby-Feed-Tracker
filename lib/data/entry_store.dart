import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/appointment.dart';
import '../models/entry.dart';
import '../models/family.dart';
import '../models/live_timer.dart';

/// Holds every logged entry in memory and persists it locally.
class EntryStore extends ChangeNotifier {
  // The key predates non-feeding entries; kept so existing data still loads.
  static const _feedingsKey = 'feedings_v1';
  static const _babyNameKey = 'baby_name';
  static const _onboardedKey = 'onboarded';
  static const _credentialsKey = 'credentials';
  static const _liveKey = 'live_timer';
  static const _birthDateKey = 'baby_birth_date';
  static const _photoKey = 'baby_photo';
  static const _accountKey = 'account';
  static const _familyKey = 'family';
  static const _joinCodeKey = 'join_code';
  static const _relationshipKey = 'my_relationship';
  static const _appointmentsKey = 'appointments';
  static const _dismissedKey = 'dismissed_appointment';
  static const _hiddenAveragesKey = 'hidden_averages';
  static const _hiddenQuickKey = 'hidden_quick_actions';

  SharedPreferences? _prefs;
  final List<Entry> _entries = [];
  String _babyName = 'My baby';
  bool _onboarded = false;
  LiveTimer? _live;
  DateTime? _birthDate;
  Uint8List? _photo;
  Account? _account;
  final List<Caregiver> _family = [];
  String? _joinCode;
  String _myRelationship = '';
  final List<Appointment> _appointments = [];
  String? _dismissedAppointment;

  List<Entry> get entries => List.unmodifiable(_entries);
  String get babyName => _babyName;

  /// Whether the first-time welcome has been seen (or skipped).
  bool get onboarded => _onboarded;

  /// The baby's date of birth, if set.
  DateTime? get birthDate => _birthDate;

  /// The baby's photo (JPEG or PNG bytes), if set.
  Uint8List? get photo => _photo;

  /// Who is signed in; null when signed out. Accounts live on this device
  /// until the server is connected.
  Account? get account => _account;

  /// People invited to help track the baby, oldest invite first.
  List<Caregiver> get family => List.unmodifiable(_family);

  /// Calendar appointments, soonest first.
  List<Appointment> get appointments =>
      List.unmodifiable(_appointments.toList()..sort((a, b) => a.start.compareTo(b.start)));

  /// The next appointment from [now] (including one in the last hour, which
  /// may still be going on), or null.
  Appointment? nextAppointment(DateTime now) {
    final from = now.subtract(const Duration(hours: 1));
    for (final a in appointments) {
      if (!a.start.isBefore(from)) return a;
    }
    return null;
  }

  /// The appointment whose reminder on Today was dismissed.
  String? get dismissedAppointment => _dismissedAppointment;

  Set<String> _hiddenAverages = {};

  /// Trends cards the parent closed (by name, such as "Formula").
  Set<String> get hiddenAverages => Set.unmodifiable(_hiddenAverages);

  /// Closes ([hidden] true) or brings back the Trends card called [name].
  Future<void> setAverageHidden(String name, bool hidden) async {
    hidden ? _hiddenAverages.add(name) : _hiddenAverages.remove(name);
    notifyListeners();
    await _prefs?.setStringList(_hiddenAveragesKey, _hiddenAverages.toList());
  }

  Set<String> _hiddenQuick = {};

  /// Quick add buttons on Today the parent closed (by id, such as "wet").
  Set<String> get hiddenQuickActions => Set.unmodifiable(_hiddenQuick);

  /// Closes ([hidden] true) or brings back the quick add button [id].
  Future<void> setQuickActionHidden(String id, bool hidden) async {
    hidden ? _hiddenQuick.add(id) : _hiddenQuick.remove(id);
    notifyListeners();
    await _prefs?.setStringList(_hiddenQuickKey, _hiddenQuick.toList());
  }

  /// Hides Today's reminder for appointment [id]; the next one still shows.
  Future<void> dismissAppointment(String id) async {
    _dismissedAppointment = id;
    notifyListeners();
    await _prefs?.setString(_dismissedKey, id);
  }

  /// A code entered under Join a family, waiting for syncing to connect.
  String? get joinCode => _joinCode;

  /// Who the person using this phone is to the baby: "Mum", "Nanny", or typed.
  String get myRelationship => _myRelationship;

  /// The breastfeeding or pumping timer started from Today, if any.
  LiveTimer? get live => _live;

  Entry? get lastFeeding => lastWhere((e) => e.type.isFeeding);

  /// The most recent entry (by start time) that matches [test].
  Entry? lastWhere(bool Function(Entry f) test) {
    Entry? last;
    for (final f in _entries) {
      if (test(f) && (last == null || f.start.isAfter(last.start))) last = f;
    }
    return last;
  }

  Future<void> load() async {
    _prefs = await SharedPreferences.getInstance();
    final raw = _prefs!.getString(_feedingsKey);
    _entries.clear();
    if (raw != null) {
      final list = jsonDecode(raw) as List<dynamic>;
      _entries.addAll(
        list.map((e) => Entry.fromJson(e as Map<String, dynamic>)),
      );
    }
    // People who used the app before the welcome existed have skipped it.
    _onboarded =
        _prefs!.getBool(_onboardedKey) ?? (raw != null || _prefs!.containsKey(_babyNameKey));
    _babyName = _prefs!.getString(_babyNameKey) ?? _babyName;
    final birth = _prefs!.getString(_birthDateKey);
    _birthDate = birth == null ? null : DateTime.tryParse(birth);
    final photo = _prefs!.getString(_photoKey);
    _photo = photo == null ? null : base64Decode(photo);
    final account = _prefs!.getString(_accountKey);
    _account =
        account == null ? null : Account.fromJson(jsonDecode(account) as Map<String, dynamic>);
    final family = _prefs!.getString(_familyKey);
    _family
      ..clear()
      ..addAll(family == null
          ? const []
          : (jsonDecode(family) as List<dynamic>)
              .map((e) => Caregiver.fromJson(e as Map<String, dynamic>)));
    _joinCode = _prefs!.getString(_joinCodeKey);
    _myRelationship = _prefs!.getString(_relationshipKey) ?? '';
    _dismissedAppointment = _prefs!.getString(_dismissedKey);
    _hiddenAverages = {...?_prefs!.getStringList(_hiddenAveragesKey)};
    _hiddenQuick = {...?_prefs!.getStringList(_hiddenQuickKey)};
    final appointments = _prefs!.getString(_appointmentsKey);
    _appointments
      ..clear()
      ..addAll(appointments == null
          ? const []
          : (jsonDecode(appointments) as List<dynamic>)
              .map((e) => Appointment.fromJson(e as Map<String, dynamic>)));
    final live = _prefs!.getString(_liveKey);
    _live = live == null ? null : LiveTimer.fromJson(jsonDecode(live) as Map<String, dynamic>);
    notifyListeners();
  }

  String newId() => DateTime.now().microsecondsSinceEpoch.toString();

  /// Adds or replaces [feeding]. New entries are credited to whoever is
  /// signed in; an edit keeps the original author.
  Future<void> upsert(Entry feeding) async {
    final i = _entries.indexWhere((f) => f.id == feeding.id);
    var entry = feeding;
    if (entry.by.isEmpty) {
      final author = i >= 0 ? _entries[i].by : (_account?.name ?? '');
      if (author.isNotEmpty) entry = entry.withAuthor(author);
    }
    if (i >= 0) {
      _entries[i] = entry;
    } else {
      _entries.add(entry);
    }
    notifyListeners();
    await _save();
  }

  Future<void> delete(String id) async {
    _entries.removeWhere((f) => f.id == id);
    notifyListeners();
    await _save();
  }

  /// Starts, replaces or updates the live timer; null clears it.
  Future<void> setLive(LiveTimer? timer) async {
    _live = timer;
    notifyListeners();
    if (timer == null) {
      await _prefs?.remove(_liveKey);
    } else {
      await _prefs?.setString(_liveKey, jsonEncode(timer.toJson()));
    }
  }

  Future<void> setBabyName(String name) async {
    _babyName = name.trim().isEmpty ? 'My baby' : name.trim();
    notifyListeners();
    await _prefs?.setString(_babyNameKey, _babyName);
  }

  /// Whether the baby's name and date of birth are set. Until they are,
  /// Today asks for them.
  bool get hasBabyDetails => _babyName != 'My baby' && _birthDate != null;

  /// The welcome is done: from now on the app opens on Today.
  Future<void> finishOnboarding() async {
    _onboarded = true;
    notifyListeners();
    await _prefs?.setBool(_onboardedKey, true);
  }

  Future<void> setBirthDate(DateTime? date) async {
    _birthDate = date;
    notifyListeners();
    if (date == null) {
      await _prefs?.remove(_birthDateKey);
    } else {
      await _prefs?.setString(_birthDateKey, date.toIso8601String());
    }
  }

  Future<void> setPhoto(Uint8List? bytes) async {
    _photo = bytes;
    notifyListeners();
    if (bytes == null) {
      await _prefs?.remove(_photoKey);
    } else {
      await _prefs?.setString(_photoKey, base64Encode(bytes));
    }
  }

  /// Signs in on this device. Entries are kept either way.
  /// Makes an account on this phone, with the password kept only as a
  /// salted hash, and signs in. Until the sync server exists an account
  /// lives on the phone it was made on.
  Future<void> createAccount(Account account, String password) async {
    final salt = base64Encode(List.generate(16, (_) => Random.secure().nextInt(256)));
    await _prefs?.setString(
      _credentialsKey,
      jsonEncode({
        ...account.toJson(),
        'salt': salt,
        'hash': _hash(password, salt),
      }),
    );
    await signIn(account);
  }

  /// Logs in with an account made on this phone. Returns why it failed, or
  /// null once signed in.
  Future<String?> logIn(String email, String password) async {
    final raw = _prefs?.getString(_credentialsKey);
    final saved = raw == null ? null : jsonDecode(raw) as Map<String, dynamic>;
    if (saved == null || (saved['email'] as String).toLowerCase() != email.trim().toLowerCase()) {
      return 'There is no account for this email on this phone yet. Create one instead.';
    }
    if (_hash(password, saved['salt'] as String) != saved['hash']) {
      return 'That password is not right.';
    }
    await signIn(Account.fromJson(saved));
    return null;
  }

  /// Whether an account was made on this phone, to offer logging in.
  bool get hasSavedAccount => _prefs?.containsKey(_credentialsKey) ?? false;

  /// The password hashed with its salt many times over, so the stored value
  /// can't be reversed quickly.
  static String _hash(String password, String salt) {
    var bytes = utf8.encode('$salt:$password');
    for (var i = 0; i < 10000; i++) {
      bytes = Uint8List.fromList(sha256.convert(bytes).bytes);
    }
    return base64Encode(bytes);
  }

  Future<void> signIn(Account account) async {
    _account = account;
    notifyListeners();
    await _prefs?.setString(_accountKey, jsonEncode(account.toJson()));
  }

  /// Adds or updates someone in the family (an invite, or a resend).
  Future<void> saveCaregiver(Caregiver c) async {
    final i = _family.indexWhere((f) => f.id == c.id);
    if (i >= 0) {
      _family[i] = c;
    } else {
      _family.add(c);
    }
    notifyListeners();
    await _saveFamily();
  }

  Future<void> removeCaregiver(String id) async {
    _family.removeWhere((f) => f.id == id);
    notifyListeners();
    await _saveFamily();
  }

  Future<void> _saveFamily() =>
      _prefs?.setString(_familyKey, jsonEncode(_family.map((f) => f.toJson()).toList())) ??
      Future.value();

  Future<void> saveAppointment(Appointment a) async {
    final i = _appointments.indexWhere((x) => x.id == a.id);
    if (i >= 0) {
      _appointments[i] = a;
    } else {
      _appointments.add(a);
    }
    notifyListeners();
    await _saveAppointments();
  }

  Future<void> deleteAppointment(String id) async {
    _appointments.removeWhere((a) => a.id == id);
    notifyListeners();
    await _saveAppointments();
  }

  Future<void> _saveAppointments() =>
      _prefs?.setString(
          _appointmentsKey, jsonEncode(_appointments.map((a) => a.toJson()).toList())) ??
      Future.value();

  /// Keeps a join code until syncing can use it; null clears it.
  Future<void> setMyRelationship(String relationship) async {
    _myRelationship = relationship.trim();
    notifyListeners();
    await _prefs?.setString(_relationshipKey, _myRelationship);
  }

  Future<void> setJoinCode(String? code) async {
    _joinCode = code;
    notifyListeners();
    if (code == null) {
      await _prefs?.remove(_joinCodeKey);
    } else {
      await _prefs?.setString(_joinCodeKey, code);
    }
  }

  /// Signs out. Entries and the baby's profile stay on the device.
  Future<void> signOut() async {
    _account = null;
    notifyListeners();
    await _prefs?.remove(_accountKey);
  }

  Future<void> _save() async {
    await _prefs?.setString(
      _feedingsKey,
      jsonEncode(_entries.map((f) => f.toJson()).toList()),
    );
  }
}

/// The signed-in parent or carer.
class Account {
  const Account({required this.name, required this.email});

  final String name;
  final String email;

  Map<String, dynamic> toJson() => {'name': name, 'email': email};

  factory Account.fromJson(Map<String, dynamic> json) =>
      Account(name: json['name'] as String? ?? '', email: json['email'] as String? ?? '');
}
