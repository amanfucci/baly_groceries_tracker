import 'package:flutter/material.dart';

import '../../../core/utils/context_extensions.dart';
import '../../../services/automatic_backup_service.dart';

class AutomaticBackupSettingsTile extends StatefulWidget {
  const AutomaticBackupSettingsTile({super.key, required this.isProcessing});

  final bool isProcessing;

  @override
  State<AutomaticBackupSettingsTile> createState() =>
      _AutomaticBackupSettingsTileState();
}

class _AutomaticBackupSettingsTileState
    extends State<AutomaticBackupSettingsTile> {
  AutomaticBackupSettings? _settings;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final settings = await AutomaticBackupService.loadSettings();
      if (mounted) setState(() => _settings = settings);
    } catch (error) {
      debugPrint('Could not read automatic backup settings: $error');
      if (mounted) setState(() => _settings = const AutomaticBackupSettings());
    }
  }

  Future<void> _change(
      Future<AutomaticBackupSettings?> Function() action) async {
    setState(() => _busy = true);
    try {
      final settings = await action();
      if (settings != null && mounted) setState(() => _settings = settings);
    } catch (error) {
      debugPrint('Could not update automatic backup settings: $error');
      await _load();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.loc.automaticBackupSettingsError)),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<AutomaticBackupSettings?> _setEnabled(
    AutomaticBackupSettings settings,
    bool enabled,
  ) async {
    final updated = settings.copyWith(enabled: enabled);
    if (enabled && updated.folderUri == null) {
      final selected = await AutomaticBackupService.selectFolder(updated);
      if (selected == null) return null;
      await AutomaticBackupService.updateSchedule(true);
      return selected;
    }
    await AutomaticBackupService.saveSettings(updated);
    await AutomaticBackupService.updateSchedule(enabled);
    return updated;
  }

  Future<AutomaticBackupSettings?> _editLimit(
    AutomaticBackupSettings settings,
  ) async {
    final limit = await showDialog<int>(
      context: context,
      builder: (context) => _BackupLimitDialog(limit: settings.limit),
    );
    if (limit == null) return null;
    final updated = settings.copyWith(limit: limit);
    await AutomaticBackupService.saveSettings(updated);
    return updated;
  }

  @override
  Widget build(BuildContext context) {
    final settings = _settings;
    if (settings == null) return const SizedBox.shrink();
    final loc = context.loc;
    final canEdit = !_busy && !widget.isProcessing;
    return Card(
      elevation: 0,
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      child: Column(
        children: [
          SwitchListTile(
            secondary: const Icon(Icons.schedule_outlined),
            title: Text(loc.automaticDailyBackup),
            subtitle: Text(loc.automaticDailyBackupSubtitle),
            value: settings.enabled,
            onChanged: canEdit
                ? (enabled) => _change(() => _setEnabled(settings, enabled))
                : null,
          ),
          ListTile(
            leading: const Icon(Icons.folder_outlined),
            title: Text(loc.automaticBackupFolder),
            subtitle:
                Text(settings.folderName ?? loc.automaticBackupChooseFolder),
            onTap: canEdit
                ? () =>
                    _change(() => AutomaticBackupService.selectFolder(settings))
                : null,
          ),
          ListTile(
            leading: const Icon(Icons.history_outlined),
            title: Text(loc.automaticBackupLimit),
            subtitle: Text(loc.automaticBackupKeepCount(settings.limit)),
            onTap: canEdit ? () => _change(() => _editLimit(settings)) : null,
          ),
        ],
      ),
    );
  }
}

class _BackupLimitDialog extends StatefulWidget {
  const _BackupLimitDialog({required this.limit});

  final int limit;

  @override
  State<_BackupLimitDialog> createState() => _BackupLimitDialogState();
}

class _BackupLimitDialogState extends State<_BackupLimitDialog> {
  final _formKey = GlobalKey<FormState>();
  late final _controller = TextEditingController(text: widget.limit.toString());

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  int? get _limit {
    final text = _controller.text.trim().replaceAllMapped(
      RegExp('[٠-٩۰-۹]'),
      (match) {
        final digit = match[0]!.codeUnitAt(0);
        return (digit - (digit >= 0x6F0 ? 0x6F0 : 0x660)).toString();
      },
    );
    return RegExp(r'^[0-9]+$').hasMatch(text) ? int.tryParse(text) : null;
  }

  void _submit() {
    if (_formKey.currentState!.validate()) Navigator.pop(context, _limit);
  }

  @override
  Widget build(BuildContext context) {
    final loc = context.loc;
    return AlertDialog(
      title: Text(loc.automaticBackupLimit),
      content: Form(
        key: _formKey,
        child: TextFormField(
          controller: _controller,
          autofocus: true,
          keyboardType: TextInputType.number,
          onFieldSubmitted: (_) => _submit(),
          validator: (_) =>
              (_limit ?? 0) > 0 ? null : loc.automaticBackupInvalidLimit,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(loc.cancelLabel),
        ),
        FilledButton(onPressed: _submit, child: Text(loc.saveLabel)),
      ],
    );
  }
}
