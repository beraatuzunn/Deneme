import 'package:flutter/material.dart';

import '../data/models.dart';

/// Rozetteki baş harf (Türkçe i/ı büyütmesiyle).
String initialOf(String? name) {
  final text = name?.trim() ?? '';
  if (text.isEmpty) return '?';
  final first = text.characters.first;
  return switch (first) {
    'i' => 'İ',
    'ı' => 'I',
    _ => first.toUpperCase(),
  };
}

/// Seçilen üyenin kimliği; '' atamayı kaldırır, null vazgeçildi.
Future<String?> pickAssignee(BuildContext context, List<Member> members) =>
    showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            for (final member in members)
              ListTile(
                key: Key('pick-${member.id}'),
                leading: CircleAvatar(child: Text(initialOf(member.name))),
                title: Text(member.name),
                onTap: () => Navigator.pop(context, member.id),
              ),
            ListTile(
              leading: const Icon(Icons.person_off_outlined),
              title: const Text('Atamayı kaldır'),
              onTap: () => Navigator.pop(context, ''),
            ),
          ],
        ),
      ),
    );
