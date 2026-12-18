import 'package:flutter/material.dart';

import '../models/visit.dart';
import 'visits_controller.dart';

class LogVisitScreen extends StatefulWidget {
  final VisitsController controller;

  const LogVisitScreen({super.key, required this.controller});

  @override
  State<LogVisitScreen> createState() => _LogVisitScreenState();
}

class _LogVisitScreenState extends State<LogVisitScreen> {
  final _shopController = TextEditingController();
  final _noteController = TextEditingController();

  VisitOutcome? _outcome;
  String? _shopError;
  String? _outcomeError;
  bool _saving = false;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Log a visit')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          children: [
            Text('Shop', style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 8),
            TextField(
              controller: _shopController,
              autofocus: true,
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.next,
              decoration: InputDecoration(
                hintText: 'Name on the shop front',
                errorText: _shopError,
                filled: true,
                border: const OutlineInputBorder(),
              ),
              onChanged: (_) {
                if (_shopError != null) {
                  setState(() => _shopError = null);
                }
              },
            ),
            const SizedBox(height: 20),
            Text('Outcome', style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final outcome in VisitOutcome.values)
                  ChoiceChip(
                    label: Text(outcome.label),
                    selected: _outcome == outcome,
                    onSelected: (_) {
                      setState(() {
                        _outcome = outcome;
                        _outcomeError = null;
                      });
                    },
                  ),
              ],
            ),
            if (_outcomeError != null) ...[
              const SizedBox(height: 8),
              Text(
                _outcomeError!,
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(color: scheme.error),
              ),
            ],
            const SizedBox(height: 20),
            Text('Note', style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 8),
            TextField(
              controller: _noteController,
              textCapitalization: TextCapitalization.sentences,
              minLines: 3,
              maxLines: 5,
              decoration: const InputDecoration(
                hintText: 'Optional. What should the next person know?',
                filled: true,
                alignLabelWithHint: true,
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: _saving ? null : _save,
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(52),
              ),
              child: Text(_saving ? 'Saving…' : 'Save visit'),
            ),
            const SizedBox(height: 8),
            Text(
              'Saved on this phone first. Sync runs after that, and retries if it fails.',
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: scheme.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _shopController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final shopName = _shopController.text.trim();
    final outcome = _outcome;
    final shopError = shopName.isEmpty ? 'Enter the shop name' : null;
    final outcomeError = outcome == null ? 'Choose an outcome' : null;
    if (shopError != null || outcome == null) {
      setState(() {
        _shopError = shopError;
        _outcomeError = outcomeError;
      });
      return;
    }

    setState(() => _saving = true);
    try {
      await widget.controller.logVisit(
        shopName: shopName,
        outcome: outcome,
        note: _noteController.text,
      );
      if (!mounted) return;
      Navigator.of(context).pop();
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not save this visit. Try again.')),
      );
    }
  }
}
