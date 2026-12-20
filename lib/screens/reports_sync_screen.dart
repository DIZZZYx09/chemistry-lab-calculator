import 'package:material_ui/material_ui.dart';
import '../models/calculation_record.dart';
import '../services/appwrite_sync_service.dart';
import '../services/pdf_report_service.dart';

class ReportsSyncScreen extends StatefulWidget {
  final AppwriteSyncService syncService;

  const ReportsSyncScreen({super.key, required this.syncService});

  @override
  State<ReportsSyncScreen> createState() => _ReportsSyncScreenState();
}

class _ReportsSyncScreenState extends State<ReportsSyncScreen> {
  final Set<String> _selectedIds = {};

  void _toggleSelectAll(List<CalculationRecord> records) {
    setState(() {
      if (_selectedIds.length == records.length && records.isNotEmpty) {
        _selectedIds.clear();
      } else {
        _selectedIds
          ..clear()
          ..addAll(records.map((r) => r.localId));
      }
    });
  }

  Future<void> _showAuthDialog({required bool isRegister}) async {
    await showDialog<void>(
      context: context,
      builder: (_) => _AuthDialog(
        syncService: widget.syncService,
        isRegister: isRegister,
      ),
    );
  }

  Future<void> _exportPdf(List<CalculationRecord> allRecords) async {
    final chosen = _selectedIds.isEmpty
        ? allRecords
        : allRecords.where((r) => _selectedIds.contains(r.localId)).toList();

    if (chosen.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No calculation records to export.')),
      );
      return;
    }

    final metadata = await showDialog<({String title, String analyst})>(
      context: context,
      builder: (_) => _ExportPdfDialog(
        recordCount: chosen.length,
        initialAnalyst: widget.syncService.currentUser?.name ?? '',
      ),
    );

    if (metadata != null) {
      await PdfReportService.previewAndShare(
        reportTitle: metadata.title,
        analystName: metadata.analyst,
        records: chosen,
      );
    }
  }

  Future<void> _confirmClearHistory() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Clear Local History?'),
        content: const Text(
          'This removes saved calculations from this device. Synced cloud records remain in Appwrite.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Clear'),
          ),
        ],
      ),
    );
    if (ok == true) {
      await widget.syncService.clearLocalHistory();
      setState(() => _selectedIds.clear());
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return ListenableBuilder(
      listenable: widget.syncService,
      builder: (context, _) {
        final svc = widget.syncService;
        final records = svc.records;
        final allSelected =
            records.isNotEmpty && _selectedIds.length == records.length;

        return CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Icon(
                              svc.isSignedIn
                                  ? Icons.cloud_done
                                  : Icons.cloud_off,
                              color: svc.isSignedIn
                                  ? Colors.green
                                  : theme.colorScheme.onSurfaceVariant,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    svc.isSignedIn
                                        ? (svc.currentUser?.email ??
                                            'Signed In')
                                        : 'Offline Mode (Appwrite Sync)',
                                    style: theme.textTheme.titleSmall?.copyWith(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  Text(
                                    svc.statusMessage ??
                                        '${svc.unsyncedCount} unsynced local record(s)',
                                    style: theme.textTheme.bodySmall,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        if (!svc.isSignedIn)
                          Row(
                            children: [
                              Expanded(
                                child: FilledButton(
                                  onPressed: () =>
                                      _showAuthDialog(isRegister: false),
                                  child: const Text('Sign In'),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: OutlinedButton(
                                  onPressed: () =>
                                      _showAuthDialog(isRegister: true),
                                  child: const Text('Register'),
                                ),
                              ),
                            ],
                          )
                        else
                          Row(
                            children: [
                              Expanded(
                                child: FilledButton.icon(
                                  onPressed: svc.isSyncing ? null : svc.syncNow,
                                  icon: svc.isSyncing
                                      ? const SizedBox(
                                          width: 16,
                                          height: 16,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                          ),
                                        )
                                      : const Icon(Icons.sync),
                                  label: const Text('Sync Now'),
                                ),
                              ),
                              const SizedBox(width: 8),
                              OutlinedButton(
                                onPressed: svc.signOut,
                                child: const Text('Sign Out'),
                              ),
                            ],
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                child: Row(
                  children: [
                    Text(
                      'History (${records.length})',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const Spacer(),
                    if (records.isNotEmpty) ...[
                      TextButton(
                        onPressed: () => _toggleSelectAll(records),
                        child: Text(allSelected ? 'Unselect All' : 'Select All'),
                      ),
                      IconButton(
                        tooltip: 'Clear Local History',
                        icon: const Icon(Icons.delete_sweep_outlined),
                        onPressed: _confirmClearHistory,
                      ),
                    ],
                  ],
                ),
              ),
            ),
            if (records.isEmpty)
              const SliverFillRemaining(
                hasScrollBody: false,
                child: Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Text(
                      'No calculations saved yet.\nUse any calculator tab to log results here.',
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                sliver: SliverList.builder(
                  itemCount: records.length,
                  itemBuilder: (context, index) {
                    final rec = records[index];
                    final checked = _selectedIds.contains(rec.localId);
                    return Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      child: CheckboxListTile(
                        value: checked,
                        controlAffinity: ListTileControlAffinity.leading,
                        onChanged: (val) {
                          setState(() {
                            if (val == true) {
                              _selectedIds.add(rec.localId);
                            } else {
                              _selectedIds.remove(rec.localId);
                            }
                          });
                        },
                        title: Text(
                          rec.calculatorType,
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        subtitle: Text(
                          '${rec.inputsSummary}\nResult: ${rec.resultSummary}',
                        ),
                        isThreeLine: true,
                        secondary: IconButton(
                          icon: const Icon(Icons.delete_outline),
                          tooltip: 'Delete',
                          onPressed: () async {
                            _selectedIds.remove(rec.localId);
                            await svc.deleteRecord(rec);
                          },
                        ),
                      ),
                    );
                  },
                ),
              ),
            SliverToBoxAdapter(
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                  child: SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed:
                          records.isEmpty ? null : () => _exportPdf(records),
                      icon: const Icon(Icons.picture_as_pdf),
                      label: Text(
                        _selectedIds.isEmpty
                            ? 'Export All to PDF Lab Report'
                            : 'Export Selected (${_selectedIds.length}) to PDF',
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _AuthDialog extends StatefulWidget {
  final AppwriteSyncService syncService;
  final bool isRegister;

  const _AuthDialog({
    required this.syncService,
    required this.isRegister,
  });

  @override
  State<_AuthDialog> createState() => _AuthDialogState();
}

class _AuthDialogState extends State<_AuthDialog> {
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  String? _errorText;
  bool _submitting = false;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() {
      _submitting = true;
      _errorText = null;
    });

    final err = widget.isRegister
        ? await widget.syncService.register(
            name: _nameCtrl.text,
            email: _emailCtrl.text,
            password: _passwordCtrl.text,
          )
        : await widget.syncService.signIn(
            email: _emailCtrl.text,
            password: _passwordCtrl.text,
          );

    if (!mounted) return;
    if (err != null) {
      setState(() {
        _submitting = false;
        _errorText = err;
      });
    } else {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
        widget.isRegister ? 'Create Appwrite Account' : 'Sign In to Appwrite',
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (widget.isRegister) ...[
              TextField(
                controller: _nameCtrl,
                decoration: const InputDecoration(
                  labelText: 'Full Name',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
            ],
            TextField(
              controller: _emailCtrl,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(
                labelText: 'Email',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _passwordCtrl,
              obscureText: true,
              decoration: const InputDecoration(
                labelText: 'Password (min 8 chars)',
                border: OutlineInputBorder(),
              ),
            ),
            if (_errorText != null) ...[
              const SizedBox(height: 10),
              Text(
                _errorText!,
                style: TextStyle(
                  color: Theme.of(context).colorScheme.error,
                  fontSize: 12,
                ),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _submitting ? null : () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _submitting ? null : _submit,
          child: Text(widget.isRegister ? 'Register' : 'Sign In'),
        ),
      ],
    );
  }
}

class _ExportPdfDialog extends StatefulWidget {
  final int recordCount;
  final String initialAnalyst;

  const _ExportPdfDialog({
    required this.recordCount,
    required this.initialAnalyst,
  });

  @override
  State<_ExportPdfDialog> createState() => _ExportPdfDialogState();
}

class _ExportPdfDialogState extends State<_ExportPdfDialog> {
  final _titleCtrl = TextEditingController(text: 'Chemistry Lab Report');
  late final TextEditingController _analystCtrl;

  @override
  void initState() {
    super.initState();
    _analystCtrl = TextEditingController(text: widget.initialAnalyst);
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _analystCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Export PDF Lab Report'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('Exporting ${widget.recordCount} calculation record(s).'),
          const SizedBox(height: 12),
          TextField(
            controller: _titleCtrl,
            decoration: const InputDecoration(
              labelText: 'Report Title',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _analystCtrl,
            decoration: const InputDecoration(
              labelText: 'Analyst / Student Name',
              border: OutlineInputBorder(),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton.icon(
          onPressed: () => Navigator.pop(
            context,
            (title: _titleCtrl.text, analyst: _analystCtrl.text),
          ),
          icon: const Icon(Icons.picture_as_pdf),
          label: const Text('Generate PDF'),
        ),
      ],
    );
  }
}