import 'package:flutter/material.dart';

import '../products/aisle.dart';

/// null: vazgeçildi.
Future<Aisle?> pickAisle(BuildContext context) => showModalBottomSheet<Aisle>(
  context: context,
  builder: (context) => SafeArea(
    child: ListView(
      shrinkWrap: true,
      children: [
        for (final aisle in Aisle.values)
          ListTile(
            title: Text(aisle.label),
            onTap: () => Navigator.pop(context, aisle),
          ),
      ],
    ),
  ),
);
