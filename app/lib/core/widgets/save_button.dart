import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

class SaveButton extends StatelessWidget {
  final bool dirty;
  final VoidCallback onSave;

  const SaveButton({super.key, required this.dirty, required this.onSave});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: Gap.xs),
    child: TextButton.icon(
      onPressed: dirty ? onSave : null,
      icon: const Icon(Icons.save_rounded),
      label: Text(dirty ? 'Lưu *' : 'Lưu'),
    ),
  );
}
