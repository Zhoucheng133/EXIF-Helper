import 'package:flutter/material.dart';
import '../i18n/strings.dart';
import '../services/amap_key_store.dart';
import 'design.dart';

class AmapDialog extends StatefulWidget {
  const AmapDialog({required this.store, super.key});
  final AmapKeyStore store;
  @override
  State<AmapDialog> createState() => _AmapDialogState();
}

class _AmapDialogState extends State<AmapDialog> {
  final input = TextEditingController();
  bool obscure = true, configured = false, busy = true, failed = false;

  @override
  void initState() {
    super.initState();
    _check();
  }

  Future<void> _check() async {
    try {
      configured = (await widget.store.read()).isNotEmpty;
    } catch (_) {
      failed = true;
    }
    if (mounted) setState(() => busy = false);
  }

  Future<void> _save(String value) async {
    if (busy) return;
    setState(() => busy = true);
    try {
      await widget.store.save(value);
      if (mounted) Navigator.pop(context, value.trim().isNotEmpty);
    } catch (_) {
      if (mounted) {
        setState(() {
          busy = false;
          failed = true;
        });
      }
    }
  }

  @override
  void dispose() {
    input.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !busy,
    child: AlertDialog(
      title: Text(
        context.tr('amapKey'),
        style: const TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
      ),
      content: SingleChildScrollView(
        child: SizedBox(
          width: 370,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                context.tr('keyHint'),
                style: TextStyle(
                  fontSize: 13,
                  color: context.subtle,
                  height: 1.55,
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: input,
                enabled: !busy,
                obscureText: obscure,
                enableSuggestions: false,
                autocorrect: false,
                enableIMEPersonalizedLearning: false,
                onChanged: (_) => setState(() {}),
                onSubmitted: (v) {
                  if (v.trim().isNotEmpty) _save(v);
                },
                decoration: InputDecoration(
                  hintText: configured ? context.tr('keyReplace') : 'Key',
                  suffixIcon: IconButton(
                    onPressed: () => setState(() => obscure = !obscure),
                    icon: Icon(
                      obscure
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                      size: 20,
                    ),
                  ),
                ),
              ),
              if (busy) const LinearProgressIndicator(),
              if (failed)
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Text(
                    context.tr('keyStorage'),
                    style: TextStyle(color: context.colors.error, fontSize: 13),
                  ),
                ),
            ],
          ),
        ),
      ),
      actions: [
        if (configured)
          TextButton(
            onPressed: busy ? null : () => _save(''),
            child: Text(
              context.tr('clear'),
              style: TextStyle(color: context.colors.error),
            ),
          ),
        TextButton(
          onPressed: busy ? null : () => Navigator.pop(context),
          child: Text(context.tr('cancel')),
        ),
        FilledButton(
          onPressed: busy || input.text.trim().isEmpty
              ? null
              : () => _save(input.text),
          child: Text(context.tr('saveKey')),
        ),
      ],
    ),
  );
}
