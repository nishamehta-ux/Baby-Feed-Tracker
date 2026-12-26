import 'dart:math';

/// What someone in the family can do.
enum Access {
  edit('Can add and edit'),
  view('View only');

  const Access(this.label);

  final String label;
}

/// Someone invited to help track the baby.
class Caregiver {
  const Caregiver({
    required this.id,
    required this.name,
    required this.access,
    required this.code,
    required this.invitedAt,
    this.relationship = '',
    this.email = '',
    this.joined = false,
  });

  final String id;
  final String name;

  /// Who they are to the family: "Grandparent", "Nanny", or typed.
  final String relationship;

  /// Only on invites sent by email before invite links.
  final String email;
  final Access access;

  /// The end of their invite link, or typed on their phone to join.
  final String code;
  final DateTime invitedAt;

  /// Set once they have joined (when syncing is available).
  final bool joined;

  Caregiver copyWith({DateTime? invitedAt, Access? access}) => Caregiver(
        id: id,
        name: name,
        relationship: relationship,
        email: email,
        access: access ?? this.access,
        code: code,
        invitedAt: invitedAt ?? this.invitedAt,
        joined: joined,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'relationship': relationship,
        'email': email,
        'access': access.name,
        'code': code,
        'invitedAt': invitedAt.toIso8601String(),
        'joined': joined,
      };

  factory Caregiver.fromJson(Map<String, dynamic> json) => Caregiver(
        id: json['id'] as String,
        name: json['name'] as String? ?? '',
        relationship: json['relationship'] as String? ?? '',
        email: json['email'] as String? ?? '',
        access: Access.values.asNameMap()[json['access']] ?? Access.edit,
        code: json['code'] as String? ?? '',
        invitedAt: DateTime.tryParse(json['invitedAt'] as String? ?? '') ?? DateTime.now(),
        joined: json['joined'] as bool? ?? false,
      );
}

/// A six-character join code without look-alike letters (no 0/O, 1/I/L).
String newInviteCode([Random? random]) {
  const chars = 'ABCDEFGHJKMNPQRSTUVWXYZ23456789';
  final r = random ?? Random.secure();
  return List.generate(6, (_) => chars[r.nextInt(chars.length)]).join();
}

/// Who someone can be to the family, offered when inviting them.
const relationships = ['Partner', 'Grandparent', 'Nanny', 'Aunt or uncle', 'Family friend'];

/// Who you can be to the baby, asked when making an account or joining.
const myRelationships = [
  'Mum',
  'Dad',
  'Parent',
  'Grandparent',
  'Nanny',
  'Aunt or uncle',
  'Family friend',
];

/// Where invite links point. Opening one in the app joins the family; it
/// needs the sync server to be live.
const inviteLinkBase = 'https://ohbabybaby.app/j/';

/// The short link that invites someone with [code].
String inviteLink(String code) => '$inviteLinkBase$code';

/// Normalises a typed code or a pasted invite link: "k7q 2mx" or
/// "https://ohbabybaby.app/j/K7Q2MX" → "K7Q2MX".
String cleanInviteCode(String typed) {
  final text = typed.trim();
  final slash = text.lastIndexOf('/');
  final code = slash >= 0 && text.contains('.') ? text.substring(slash + 1) : text;
  return code.toUpperCase().replaceAll(RegExp(r'[^A-Z0-9]'), '');
}

/// The invitation to send [to] by WhatsApp, a message or email: who it is
/// from, for which baby, and the link.
({String subject, String body}) inviteMessage({
  required Caregiver to,
  required String from,
  required String baby,
}) {
  final role = to.relationship.trim().isEmpty ? 'family' : to.relationship.trim().toLowerCase();
  return (
    subject: '$from invited you to help track $baby',
    body: '''Please accept the invitation for our $role.

$from invited you to help track $baby in Oh baby baby! (${to.access.label.toLowerCase()}).

Tap to join: ${inviteLink(to.code)}''',
  );
}
