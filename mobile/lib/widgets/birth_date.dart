import 'package:flutter/material.dart';

import '../art.dart';
import '../theme.dart';

/// An optional birth date, kept as "1999-04-23".
class BirthDateField extends StatelessWidget {
  const BirthDateField({super.key, required this.value, required this.onChanged});
  final String value;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = Palette.of(context);
    final date = DateTime.tryParse(value);
    return Labelled(
      'Birth date (optional)',
      Material(
        color: c.mist,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () async {
            final picked = await showDatePicker(
              context: context,
              initialDate: date ?? DateTime(2003),
              initialDatePickerMode: DatePickerMode.year,
              firstDate: DateTime(DateTime.now().year - 120),
              lastDate: DateTime.now().subtract(const Duration(days: 1)),
            );
            if (picked != null) onChanged(picked.toIso8601String().substring(0, 10));
          },
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 4, 4, 4),
            child: Row(children: [
              Expanded(child: Text(date == null ? 'Choose a date' : MaterialLocalizations.of(context).formatFullDate(date))),
              if (date != null)
                RoundButton('close', label: 'Clear birth date', onTap: () => onChanged(''))
              else
                const SizedBox(width: 46, height: 46, child: Center(child: AppIcon('calendar'))),
            ]),
          ),
        ),
      ),
    );
  }
}
