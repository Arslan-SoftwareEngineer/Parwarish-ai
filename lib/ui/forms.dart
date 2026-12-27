import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../core/validators.dart';
import '../data/models.dart';
import '../theme/app_theme.dart';
import 'format.dart';
import 'scope.dart';

class Field extends StatelessWidget {
  const Field(this.controller, this.label, {super.key, this.validator, this.keyboard, this.lines = 1, this.hint, this.helper, this.maxLength, this.icon, this.autofill, this.enabled = true, this.capital = TextCapitalization.none, this.onSubmitted});
  final TextEditingController controller;
  final String label;
  final String? hint, helper;
  final String? Function(String?)? validator;
  final TextInputType? keyboard;
  final int lines;
  final int? maxLength;
  final IconData? icon;
  final List<String>? autofill;
  final bool enabled;
  final TextCapitalization capital;
  final VoidCallback? onSubmitted;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: TextFormField(
          controller: controller,
          enabled: enabled,
          validator: validator,
          keyboardType: keyboard,
          textCapitalization: capital,
          autofillHints: enabled ? autofill : null,
          textInputAction: lines > 1 ? null : (onSubmitted == null ? TextInputAction.next : TextInputAction.done),
          onFieldSubmitted: onSubmitted == null ? null : (_) => onSubmitted!(),
          minLines: lines,
          maxLines: lines == 1 ? 1 : lines + 3,
          maxLength: maxLength,
          // Without a visible counter, still stop anyone pasting a whole book.
          inputFormatters: [if (maxLength == null) LengthLimitingTextInputFormatter(lines > 1 ? 2000 : 120)],
          autovalidateMode: AutovalidateMode.onUserInteraction,
          decoration: InputDecoration(labelText: label, hintText: hint, helperText: helper, prefixIcon: icon == null ? null : Icon(icon), alignLabelWithHint: lines > 1),
        ),
      );
}

/// A password with a show button and, for new ones, a strength meter.
class PasswordField extends StatefulWidget {
  const PasswordField(this.controller, this.label, {super.key, this.validator, this.meter = false, this.email, this.onSubmitted, this.isNew = false});
  final TextEditingController controller;
  final String Function()? email;
  final String label;
  final String? Function(String?)? validator;
  final bool meter, isNew;
  final VoidCallback? onSubmitted;
  @override
  State<PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState extends State<PasswordField> {
  bool _show = false;

  Widget _meter(BuildContext context) {
    final text = widget.controller.text;
    if (text.isEmpty) return const SizedBox.shrink();
    final level = Validators.passwordStrength(text, email: widget.email?.call());
    final (label, color) = switch (level) { 0 => (tr('Not accepted yet', 'ابھی قابل قبول نہیں'), Brand.coral), 1 => (tr('Fair', 'مناسب'), Brand.amberDeep), 2 => (tr('Good', 'اچھا'), Brand.leaf), _ => (tr('Strong', 'مضبوط'), Brand.leaf) };
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 8, 4, 0),
      child: Row(children: [
        for (var i = 0; i < 3; i++)
          Expanded(child: AnimatedContainer(duration: const Duration(milliseconds: 200), height: 5, margin: const EdgeInsetsDirectional.only(end: 5), decoration: BoxDecoration(borderRadius: BorderRadius.circular(5), color: i < (level == 0 ? 1 : level) ? color : Theme.of(context).colorScheme.outlineVariant))),
        const SizedBox(width: 8),
        Text(label, style: Theme.of(context).textTheme.bodySmall),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          TextFormField(
            controller: widget.controller,
            obscureText: !_show,
            validator: widget.validator,
            autocorrect: false,
            enableSuggestions: false,
            autofillHints: [widget.isNew ? AutofillHints.newPassword : AutofillHints.password],
            textInputAction: widget.onSubmitted == null ? TextInputAction.next : TextInputAction.done,
            onFieldSubmitted: widget.onSubmitted == null ? null : (_) => widget.onSubmitted!(),
            autovalidateMode: AutovalidateMode.onUserInteraction,
            decoration: InputDecoration(
              labelText: widget.label,
              prefixIcon: const Icon(Icons.lock_outline_rounded),
              suffixIcon: IconButton(tooltip: _show ? tr('Hide password', 'پاس ورڈ چھپائیں') : tr('Show password', 'پاس ورڈ دکھائیں'), icon: Icon(_show ? Icons.visibility_off_outlined : Icons.visibility_outlined), onPressed: () => setState(() => _show = !_show)),
            ),
          ),
          if (widget.meter) ListenableBuilder(listenable: widget.controller, builder: (context, _) => _meter(context)),
        ]),
      );
}

/// Date of birth, shown like the other fields and limited to ages the app supports.
class BirthDateField extends StatelessWidget {
  const BirthDateField({super.key, required this.value, required this.onChanged, required this.now, this.error});
  final DateTime? value;
  final ValueChanged<DateTime> onChanged;
  final DateTime now;
  final String? error;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Semantics(
          button: true,
          child: InkWell(
            borderRadius: BorderRadius.circular(Brand.radiusM),
            onTap: () async {
              FocusScope.of(context).unfocus();
              final d = await showDatePicker(context: context, initialDate: value ?? DateTime(now.year - 5, now.month, 1), firstDate: DateTime(now.year - 13), lastDate: now, helpText: tr('Date of birth', 'تاریخ پیدائش'));
              if (d != null) onChanged(d);
            },
            child: InputDecorator(
              isEmpty: value == null,
              decoration: InputDecoration(labelText: tr('Date of birth', 'تاریخ پیدائش'), prefixIcon: const Icon(Icons.cake_outlined), errorText: error, helperText: value == null ? tr('For children aged 2 to 12', '2 سے 12 سال کے بچوں کے لیے') : null),
              child: value == null ? null : Text('${niceDay(dayKey(value!))}  ·  ${tr('age', 'عمر')} ${Validators.ageInYears(value!, now)}'),
            ),
          ),
        ),
      );
}

/// Large chips to choose one option from.
class ChoiceRow<T> extends StatelessWidget {
  const ChoiceRow({super.key, required this.options, required this.value, required this.onChanged, this.label});
  final List<(T, String)> options;
  final T value;
  final ValueChanged<T> onChanged;
  final String? label;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          if (label != null) Padding(padding: const EdgeInsets.only(bottom: 8), child: Text(label!, style: Theme.of(context).textTheme.labelLarge)),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final (v, text) in options) ChoiceChip(label: Text(text), selected: v == value, onSelected: (_) => onChanged(v)),
          ]),
        ]),
      );
}

/// Search box with a clear button.
class SearchField extends StatefulWidget {
  const SearchField({super.key, required this.label, required this.onChanged});
  final String label;
  final ValueChanged<String> onChanged;
  @override
  State<SearchField> createState() => _SearchFieldState();
}

class _SearchFieldState extends State<SearchField> {
  final _text = TextEditingController();

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _set(String v) {
    setState(() {});
    widget.onChanged(v.trim());
  }

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: TextField(
          controller: _text,
          onChanged: _set,
          decoration: InputDecoration(
            hintText: widget.label,
            prefixIcon: const Icon(Icons.search_rounded),
            suffixIcon: _text.text.isEmpty
                ? null
                : IconButton(
                    tooltip: tr('Clear', 'صاف کریں'),
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () {
                      _text.clear();
                      _set('');
                    }),
          ),
        ),
      );
}
