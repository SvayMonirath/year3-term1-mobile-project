import 'package:flutter/material.dart';

class FormButtons extends StatelessWidget {
  const FormButtons({super.key, required this.onSave});

  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        const SizedBox(width: 10),
        ElevatedButton(onPressed: onSave, child: const Text('Save')),
      ],
    );
  }
}
