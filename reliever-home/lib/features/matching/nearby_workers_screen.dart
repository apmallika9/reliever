import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

import '../../app_state.dart';
import '../../core/network/api_exception.dart';
import '../../core/theme/app_theme.dart';
import '../../models/models.dart';
import '../../widgets/worker_badges.dart';

enum NearbySortOption { eta, rri, distance }

enum _InviteOutcome { accepted, declined, timedOut, stopped }

class NearbyWorkersScreen extends StatefulWidget {
  const NearbyWorkersScreen({super.key});

  @override
  State<NearbyWorkersScreen> createState() => _NearbyWorkersScreenState();
}

class _NearbyWorkersScreenState extends State<NearbyWorkersScreen> {
  NearbySortOption _sort = NearbySortOption.eta;
  bool _loading = true;
  String? _error;
  List<NearbyWorker> _workers = [];
  bool _autoAdvance = false;
  bool _autoRunning = false;
  String? _autoStatus;
  String? _autoActiveShiftId;
  bool _autoStopRequested = false;

  static const _inviteWaitTimeout = Duration(minutes: 2);
  static const _pollInterval = Duration(seconds: 3);

  String get _sortApi => switch (_sort) {
        NearbySortOption.eta => 'ETA',
        NearbySortOption.rri => 'RRI',
        NearbySortOption.distance => 'DISTANCE',
      };

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _autoStopRequested = true;
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final workers = await appState.listNearbyWorkers(sort: _sortApi);
      if (!mounted) return;
      setState(() {
        _workers = workers;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = error is ApiException
            ? error.displayMessage
            : 'Failed to load nearby workers';
      });
    }
  }

  Future<void> _request(NearbyWorker worker) async {
    if (worker.invitePending || worker.inviteDeclined || _autoRunning) return;
    final draft = await showModalBottomSheet<RequestDraft>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => _RequestSheet(worker: worker),
    );
    if (draft == null || !mounted) return;

    if (_autoAdvance) {
      await _runAutoAdvance(startWorker: worker, draft: draft);
      return;
    }

    try {
      await appState.inviteNearbyWorker(
        workerId: worker.workerId,
        serviceType: draft.serviceType,
        payInr: draft.payInr,
        shiftDate: draft.start,
        startTime: draft.start,
        endTime: draft.end,
        notes: draft.notes,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Request sent to ${worker.fullName}')),
      );
      await _load();
    } on ApiException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.displayMessage)),
      );
    }
  }

  List<NearbyWorker> _autoQueue(NearbyWorker startWorker) {
    final startIndex =
        _workers.indexWhere((w) => w.workerId == startWorker.workerId);
    final from = startIndex < 0 ? _workers : _workers.sublist(startIndex);
    return from.where((w) => !w.inviteDeclined && !w.invitePending).toList();
  }

  Future<void> _runAutoAdvance({
    required NearbyWorker startWorker,
    required RequestDraft draft,
  }) async {
    final queue = _autoQueue(startWorker);
    if (queue.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No workers left to request in this list')),
      );
      return;
    }

    setState(() {
      _autoAdvance = true;
      _autoRunning = true;
      _autoStopRequested = false;
      _autoStatus = 'Auto-advance started';
      _autoActiveShiftId = null;
    });

    var accepted = false;
    var acceptedName = '';

    for (var i = 0; i < queue.length; i++) {
      if (!mounted || _autoStopRequested) break;
      final candidate = queue[i];

      setState(() {
        _autoStatus =
            'Requesting ${candidate.fullName} (${i + 1}/${queue.length})…';
      });

      String shiftId;
      try {
        final result = await appState.inviteNearbyWorker(
          workerId: candidate.workerId,
          serviceType: draft.serviceType,
          payInr: draft.payInr,
          shiftDate: draft.start,
          startTime: draft.start,
          endTime: draft.end,
          notes: draft.notes,
        );
        shiftId = result.shiftId;
        if (shiftId.isEmpty) {
          await _load();
          final refreshed = _workers.where(
            (w) => w.workerId == candidate.workerId && w.invitePending,
          );
          final id = refreshed.isEmpty ? null : refreshed.first.inviteShiftId;
          shiftId = (id != null && id.isNotEmpty) ? id : '';
        }
      } on ApiException catch (error) {
        if (!mounted) break;
        setState(() {
          _autoStatus =
              'Skipped ${candidate.fullName}: ${error.displayMessage}';
        });
        continue;
      } catch (_) {
        if (!mounted) break;
        setState(() {
          _autoStatus = 'Skipped ${candidate.fullName}: could not send';
        });
        continue;
      }

      if (shiftId.isEmpty) {
        setState(() {
          _autoStatus = 'Skipped ${candidate.fullName}: missing invite id';
        });
        continue;
      }

      if (!mounted) break;
      setState(() {
        _autoActiveShiftId = shiftId;
        _autoStatus = 'Waiting on ${candidate.fullName}…';
      });
      await _load();

      final outcome = await _waitForInviteOutcome(
        shiftId: shiftId,
        workerId: candidate.workerId,
      );
      if (!mounted) break;

      if (outcome == _InviteOutcome.accepted) {
        accepted = true;
        acceptedName = candidate.fullName;
        break;
      }
      if (outcome == _InviteOutcome.stopped) {
        break;
      }

      setState(() {
        _autoStatus = outcome == _InviteOutcome.timedOut
            ? '${candidate.fullName} timed out — next…'
            : '${candidate.fullName} declined — next…';
        _autoActiveShiftId = null;
      });
      await _load();
    }

    final wasStopped = _autoStopRequested;
    if (!mounted) return;
    setState(() {
      _autoRunning = false;
      _autoActiveShiftId = null;
      _autoStatus = null;
      _autoStopRequested = false;
    });
    await _load();

    if (!mounted) return;
    if (accepted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$acceptedName accepted your request')),
      );
    } else if (wasStopped) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Auto-advance stopped')),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No one accepted — list exhausted')),
      );
    }
  }

  Future<_InviteOutcome> _waitForInviteOutcome({
    required String shiftId,
    required String workerId,
  }) async {
    final deadline = DateTime.now().add(_inviteWaitTimeout);
    while (mounted && !_autoStopRequested && DateTime.now().isBefore(deadline)) {
      try {
        final request = await appState.getRequest(shiftId);
        if (_isAcceptedStatus(request.status)) {
          return _InviteOutcome.accepted;
        }
        if (request.status == RequestStatus.cancelled ||
            request.status == RequestStatus.expired) {
          return _InviteOutcome.declined;
        }
      } catch (_) {}

      try {
        final workers = await appState.listNearbyWorkers(sort: _sortApi);
        if (mounted) {
          setState(() => _workers = workers);
        }
        final matches = workers.where((w) => w.workerId == workerId);
        final match = matches.isEmpty ? null : matches.first;
        if (match != null && match.inviteDeclined) {
          return _InviteOutcome.declined;
        }
      } catch (_) {}

      await Future<void>.delayed(_pollInterval);
    }

    if (_autoStopRequested) {
      await _safeCancel(shiftId);
      return _InviteOutcome.stopped;
    }

    await _safeCancel(shiftId);
    return _InviteOutcome.timedOut;
  }

  bool _isAcceptedStatus(RequestStatus status) {
    return status == RequestStatus.assigned ||
        status == RequestStatus.enRoute ||
        status == RequestStatus.checkedIn ||
        status == RequestStatus.completed;
  }

  Future<void> _safeCancel(String shiftId) async {
    try {
      await appState.cancelNearbyInvite(shiftId);
    } catch (_) {}
  }

  bool get _hasActiveInviteRound =>
      _autoRunning ||
      _workers.any((w) => w.invitePending || w.inviteDeclined);

  Future<void> _cancelEntireRequest() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Cancel entire request?'),
        content: const Text(
          'Stop auto-advance, withdraw any pending invites, and clear Declined so you can request workers again.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Keep going'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Cancel request'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    _autoStopRequested = true;
    try {
      await appState.cancelEntireNearbyRequest();
      if (!mounted) return;
      setState(() {
        _autoRunning = false;
        _autoActiveShiftId = null;
        _autoStatus = null;
        _autoStopRequested = false;
        _autoAdvance = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Entire request cancelled')),
      );
      await _load();
    } on ApiException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.displayMessage)),
      );
    }
  }

  Future<void> _cancel(NearbyWorker worker) async {
    if (_autoRunning) {
      await _cancelEntireRequest();
      return;
    }
    final shiftId = worker.inviteShiftId;
    if (shiftId == null || shiftId.isEmpty) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Cancel request?'),
        content: Text('Withdraw the invite sent to ${worker.fullName}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Keep'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Cancel request'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    try {
      await appState.cancelNearbyInvite(shiftId);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Request to ${worker.fullName} cancelled')),
      );
      _load();
    } on ApiException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.displayMessage)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Workers nearby',
          style: GoogleFonts.fraunces(fontWeight: FontWeight.w700),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.pop(),
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Sort by',
                  style: GoogleFonts.dmSans(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 6),
                DropdownButtonFormField<NearbySortOption>(
                  initialValue: _sort,
                  decoration: const InputDecoration(
                    isDense: true,
                    contentPadding:
                        EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  ),
                  items: const [
                    DropdownMenuItem(
                      value: NearbySortOption.eta,
                      child: Text('ETA (soonest)'),
                    ),
                    DropdownMenuItem(
                      value: NearbySortOption.rri,
                      child: Text('Reliability'),
                    ),
                    DropdownMenuItem(
                      value: NearbySortOption.distance,
                      child: Text('Distance'),
                    ),
                  ],
                  onChanged: (value) {
                    if (value == null) return;
                    setState(() => _sort = value);
                    _load();
                  },
                ),
                const SizedBox(height: 8),
                Text(
                  _loading
                      ? 'Loading…'
                      : '${_workers.length} worker${_workers.length == 1 ? '' : 's'} opted into home help nearby',
                  style: GoogleFonts.dmSans(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 8),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    'Auto-advance',
                    style: GoogleFonts.dmSans(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    _autoRunning
                        ? (_autoStatus ?? 'Running…')
                        : 'On decline or timeout, request the next worker until someone accepts',
                    style: GoogleFonts.dmSans(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  value: _autoAdvance || _autoRunning,
                  onChanged: (value) {
                    if (_autoRunning) {
                      if (!value) {
                        _cancelEntireRequest();
                      }
                      return;
                    }
                    setState(() => _autoAdvance = value);
                  },
                ),
                if (_hasActiveInviteRound)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: SizedBox(
                      width: double.infinity,
                      child: OutlinedButton(
                        onPressed: _cancelEntireRequest,
                        child: const Text('Cancel entire request'),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                    ? Center(child: Text(_error!))
                    : _workers.isEmpty
                        ? Center(
                            child: Padding(
                              padding: const EdgeInsets.all(24),
                              child: Text(
                                'No workers nearby have opted into home services yet.',
                                textAlign: TextAlign.center,
                                style: GoogleFonts.dmSans(
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ),
                          )
                        : RefreshIndicator(
                            onRefresh: _load,
                            child: ListView.separated(
                              padding: const EdgeInsets.all(16),
                              itemCount: _workers.length,
                              separatorBuilder: (_, __) =>
                                  const SizedBox(height: 12),
                              itemBuilder: (context, index) {
                                final worker = _workers[index];
                                return _NearbyWorkerCard(
                                  worker: worker,
                                  requestDisabled: _autoRunning,
                                  onRequest: () => _request(worker),
                                  onCancel: () => _cancel(worker),
                                );
                              },
                            ),
                          ),
          ),
        ],
      ),
    );
  }
}

class RequestDraft {
  const RequestDraft({
    required this.serviceType,
    required this.payInr,
    required this.start,
    required this.end,
    required this.notes,
  });

  final HomeServiceType serviceType;
  final int payInr;
  final DateTime start;
  final DateTime end;
  final String notes;
}

class _RequestSheet extends StatefulWidget {
  const _RequestSheet({required this.worker});

  final NearbyWorker worker;

  @override
  State<_RequestSheet> createState() => _RequestSheetState();
}

class _RequestSheetState extends State<_RequestSheet> {
  final _payController = TextEditingController();
  final _notesController = TextEditingController();
  late HomeServiceType _serviceType;
  late DateTime _start;
  late DateTime _end;

  @override
  void initState() {
    super.initState();
    _serviceType = widget.worker.homeCategories.isNotEmpty
        ? widget.worker.homeCategories.first
        : HomeServiceType.cleaning;
    final now = DateTime.now();
    _start = DateTime(now.year, now.month, now.day, now.hour + 1, 0);
    _end = _start.add(const Duration(hours: 3));
    if (_end.day != _start.day) {
      _end = DateTime(_start.year, _start.month, _start.day, 23, 59);
    }
  }

  @override
  void dispose() {
    _payController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _confirm() {
    final pay = int.tryParse(_payController.text.trim());
    if (pay == null || pay < 1) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a valid hourly pay')),
      );
      return;
    }
    if (!_end.isAfter(_start)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('End time must be after start time')),
      );
      return;
    }
    Navigator.of(context).pop(
      RequestDraft(
        serviceType: _serviceType,
        payInr: pay,
        start: _start,
        end: _end,
        notes: _notesController.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final timeFmt = DateFormat('h:mm a');
    final bottom = MediaQuery.of(context).viewInsets.bottom;
    final serviceItems = widget.worker.homeCategories.isNotEmpty
        ? widget.worker.homeCategories
        : HomeServiceType.values;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 16, 20, 20 + bottom),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Request help',
              style: GoogleFonts.fraunces(
                fontSize: 24,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              widget.worker.fullName,
              style: GoogleFonts.dmSans(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<HomeServiceType>(
              initialValue: _serviceType,
              decoration: const InputDecoration(labelText: 'Service'),
              items: serviceItems
                  .map(
                    (type) => DropdownMenuItem(
                      value: type,
                      child: Text(type.label),
                    ),
                  )
                  .toList(),
              onChanged: (value) {
                if (value != null) setState(() => _serviceType = value);
              },
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _payController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Hourly pay',
                prefixText: '₹ ',
              ),
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Start'),
              subtitle: Text(timeFmt.format(_start)),
              trailing: const Icon(Icons.schedule),
              onTap: () async {
                final picked = await showTimePicker(
                  context: context,
                  initialTime: TimeOfDay.fromDateTime(_start),
                );
                if (picked == null) return;
                setState(() {
                  _start = DateTime(
                    _start.year,
                    _start.month,
                    _start.day,
                    picked.hour,
                    picked.minute,
                  );
                  _end = _start.add(const Duration(hours: 3));
                });
              },
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('End'),
              subtitle: Text(timeFmt.format(_end)),
              trailing: const Icon(Icons.schedule),
              onTap: () async {
                final picked = await showTimePicker(
                  context: context,
                  initialTime: TimeOfDay.fromDateTime(_end),
                );
                if (picked == null) return;
                setState(() {
                  _end = DateTime(
                    _start.year,
                    _start.month,
                    _start.day,
                    picked.hour,
                    picked.minute,
                  );
                });
              },
            ),
            TextField(
              controller: _notesController,
              maxLines: 2,
              decoration: const InputDecoration(labelText: 'Notes (optional)'),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _confirm,
                child: const Text('Send request'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NearbyWorkerCard extends StatelessWidget {
  const _NearbyWorkerCard({
    required this.worker,
    required this.onRequest,
    required this.onCancel,
    this.requestDisabled = false,
  });

  final NearbyWorker worker;
  final VoidCallback onRequest;
  final VoidCallback onCancel;
  final bool requestDisabled;

  @override
  Widget build(BuildContext context) {
    final filled = worker.ratingAvg.round().clamp(0, 5);
    final badges = worker.badges.isNotEmpty
        ? badgesFromCodes(worker.badges)
        : computeWorkerBadges(
            ratingAvg: worker.ratingAvg,
            completedShifts: worker.completedShifts,
            verified: worker.verified,
          );
    final categories = worker.homeCategories.map((c) => c.label).join(' · ');

    return Material(
      color: AppColors.card,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.black.withValues(alpha: 0.06)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Text('⭐', style: TextStyle(fontSize: 18)),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    worker.fullName,
                    style: GoogleFonts.dmSans(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                if (worker.verified)
                  Container(
                    margin: const EdgeInsets.only(right: 6),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.success.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      'Verified',
                      style: GoogleFonts.dmSans(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: AppColors.success,
                      ),
                    ),
                  ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.success.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    worker.roleHeadline,
                    style: GoogleFonts.dmSans(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: AppColors.success,
                    ),
                  ),
                ),
              ],
            ),
            if (categories.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                categories,
                style: GoogleFonts.dmSans(
                  fontSize: 13,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
            if (worker.skillsSummary.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                'Skills: ${worker.skillsSummary}',
                style: GoogleFonts.dmSans(
                  fontSize: 13,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
            const SizedBox(height: 10),
            Text(
              '${worker.distanceKm.toStringAsFixed(1)} km · ETA ${worker.etaMinutes} min · RRI ${worker.reliabilityPercent}%',
              style: GoogleFonts.dmSans(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 6),
            Text(
              '${'★' * filled}${'☆' * (5 - filled)} ${worker.ratingAvg.toStringAsFixed(1)} · ${worker.completedShifts} jobs',
              style: GoogleFonts.dmSans(fontWeight: FontWeight.w600),
            ),
            if (badges.isNotEmpty) ...[
              const SizedBox(height: 10),
              WorkerBadgeChips(badges: badges, compact: true),
            ],
            const SizedBox(height: 12),
            if (worker.invitePending) ...[
              const SizedBox(
                width: double.infinity,
                child: FilledButton(onPressed: null, child: Text('Sent')),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: onCancel,
                  child: const Text('Cancel'),
                ),
              ),
            ] else if (worker.inviteDeclined)
              const SizedBox(
                width: double.infinity,
                child: FilledButton(onPressed: null, child: Text('Declined')),
              )
            else
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: requestDisabled ? null : onRequest,
                  child: const Text('Request'),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
