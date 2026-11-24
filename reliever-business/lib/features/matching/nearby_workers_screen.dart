import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../app_state.dart';
import '../../core/network/api_exception.dart';
import '../../core/theme/app_theme.dart';
import '../../models/models.dart';
import '../../widgets/worker_details_sheet.dart';
import 'request_worker_sheet.dart';

enum NearbySortOption { eta, rri, distance }

enum NearbyPoolFilter { all, matching, openToAny }

enum _InviteOutcome { accepted, declined, timedOut, stopped }

class NearbyWorkersScreen extends StatefulWidget {
  const NearbyWorkersScreen({super.key});

  @override
  State<NearbyWorkersScreen> createState() => _NearbyWorkersScreenState();
}

class _NearbyWorkersScreenState extends State<NearbyWorkersScreen> {
  NearbySortOption _sort = NearbySortOption.eta;
  NearbyPoolFilter _filter = NearbyPoolFilter.all;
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

  String get _sortApi => switch (_sort) {
        NearbySortOption.eta => 'ETA',
        NearbySortOption.rri => 'RRI',
        NearbySortOption.distance => 'DISTANCE',
      };

  List<NearbyWorker> get _visible {
    return switch (_filter) {
      NearbyPoolFilter.matching =>
        _workers.where((w) => w.categoryMatch).toList(),
      NearbyPoolFilter.openToAny =>
        _workers.where((w) => w.openToAny).toList(),
      NearbyPoolFilter.all => _workers,
    };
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

  Future<void> _openDetails(NearbyWorker worker) {
    return showWorkerDetailsSheet(
      context: context,
      worker: WorkerDetailsView.fromNearby(worker),
      actionLabel: worker.invitePending
          ? 'Cancel request'
          : worker.inviteDeclined
              ? 'Declined'
              : 'Request',
      onAction: () {
        if (worker.invitePending) {
          _cancel(worker);
        } else if (!worker.inviteDeclined) {
          _request(worker);
        }
      },
    );
  }

  Future<void> _request(NearbyWorker worker) async {
    if (worker.invitePending || worker.inviteDeclined || _autoRunning) return;
    final draft = await showModalBottomSheet<RequestWorkerDraft>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => RequestWorkerSheet(worker: worker),
    );
    if (draft == null || !mounted) return;

    if (_autoAdvance) {
      await _runAutoAdvance(startWorker: worker, draft: draft);
      return;
    }

    try {
      await appState.inviteNearbyWorker(
        workerId: worker.workerId,
        payInr: draft.payInr,
        shiftDate: draft.shiftDate,
        startTime: draft.startTime,
        endTime: draft.endTime,
        notes: draft.notes,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Request sent to ${worker.fullName}')),
      );
      _load();
    } on ApiException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.displayMessage)),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not send request')),
      );
    }
  }

  List<NearbyWorker> _autoQueue(NearbyWorker startWorker) {
    final visible = _visible;
    final startIndex =
        visible.indexWhere((w) => w.workerId == startWorker.workerId);
    final from = startIndex < 0 ? visible : visible.sublist(startIndex);
    return from.where((w) => !w.inviteDeclined && !w.invitePending).toList();
  }

  Future<void> _runAutoAdvance({
    required NearbyWorker startWorker,
    required RequestWorkerDraft draft,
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
          payInr: draft.payInr,
          shiftDate: draft.shiftDate,
          startTime: draft.startTime,
          endTime: draft.endTime,
          notes: draft.notes,
        );
        shiftId = result.shiftId;
        if (shiftId.isEmpty) {
          // Fall back to nearby refresh for pending shift id.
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

      // Declined / timed out / expired → continue to next.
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
        const SnackBar(
          content: Text('No one accepted — list exhausted'),
        ),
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
        final shift = await appState.getShift(shiftId);
        if (_isAcceptedStatus(shift.status)) {
          return _InviteOutcome.accepted;
        }
        if (shift.status == ShiftStatus.cancelled ||
            shift.status == ShiftStatus.expired) {
          return _InviteOutcome.declined;
        }
      } catch (_) {
        // Keep polling; nearby refresh below is a backup signal.
      }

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
        if (match != null && !match.invitePending && !match.inviteDeclined) {
          // Pending cleared without decline — re-check shift once more.
          try {
            final shift = await appState.getShift(shiftId);
            if (_isAcceptedStatus(shift.status)) {
              return _InviteOutcome.accepted;
            }
            if (shift.status == ShiftStatus.cancelled ||
                shift.status == ShiftStatus.expired) {
              return _InviteOutcome.declined;
            }
          } catch (_) {}
        }
      } catch (_) {}

      await Future<void>.delayed(_pollInterval);
    }

    if (_autoStopRequested) {
      await _safeCancel(shiftId);
      return _InviteOutcome.stopped;
    }

    // Timed out — cancel this invite and move on.
    await _safeCancel(shiftId);
    return _InviteOutcome.timedOut;
  }

  bool _isAcceptedStatus(ShiftStatus status) {
    return status == ShiftStatus.assigned ||
        status == ShiftStatus.enRoute ||
        status == ShiftStatus.checkedIn ||
        status == ShiftStatus.completed;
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

    if (_autoRunning) {
      setState(() {
        _autoStopRequested = true;
        _autoStatus = 'Cancelling…';
      });
    }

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
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not cancel request')),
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
        content: Text(
          'Withdraw the invite sent to ${worker.fullName}?',
        ),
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
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not cancel request')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final matchingCount = _workers.where((w) => w.categoryMatch).length;
    final openCount = _workers.where((w) => w.openToAny).length;
    final visible = _visible;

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
                  'Matching = preferred your business type (e.g. Pharmacy).\n'
                  'Open to any = no business type set; skills like Cashier/Billing are not a type.',
                  style: GoogleFonts.dmSans(
                    fontSize: 12,
                    height: 1.35,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  children: [
                    ChoiceChip(
                      label: Text('All (${_workers.length})'),
                      selected: _filter == NearbyPoolFilter.all,
                      onSelected: (_) =>
                          setState(() => _filter = NearbyPoolFilter.all),
                    ),
                    ChoiceChip(
                      label: Text('Matching ($matchingCount)'),
                      selected: _filter == NearbyPoolFilter.matching,
                      onSelected: (_) =>
                          setState(() => _filter = NearbyPoolFilter.matching),
                    ),
                    ChoiceChip(
                      label: Text('Open to any ($openCount)'),
                      selected: _filter == NearbyPoolFilter.openToAny,
                      onSelected: (_) =>
                          setState(() => _filter = NearbyPoolFilter.openToAny),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Text(
                      'Sort by',
                      style: GoogleFonts.dmSans(
                        fontWeight: FontWeight.w600,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: DropdownButtonFormField<NearbySortOption>(
                        key: ValueKey(_sort),
                        initialValue: _sort,
                        decoration: const InputDecoration(
                          isDense: true,
                          border: OutlineInputBorder(),
                          contentPadding: EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                        ),
                        items: const [
                          DropdownMenuItem(
                            value: NearbySortOption.eta,
                            child: Text('ETA (lowest first)'),
                          ),
                          DropdownMenuItem(
                            value: NearbySortOption.rri,
                            child: Text('Reliability (RRI)'),
                          ),
                          DropdownMenuItem(
                            value: NearbySortOption.distance,
                            child: Text('Distance'),
                          ),
                        ],
                        onChanged: _autoRunning
                            ? null
                            : (value) {
                                if (value == null) return;
                                setState(() => _sort = value);
                                _load();
                              },
                      ),
                    ),
                  ],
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
                  // Stay visually ON while a cascade is in progress (disabled
                  // switches look "off" on web even when value is true).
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
                    : visible.isEmpty
                        ? Center(
                            child: Padding(
                              padding: const EdgeInsets.all(24),
                              child: Text(
                                _filter == NearbyPoolFilter.matching
                                    ? 'No matching workers nearby. '
                                        'Workers need your business type (e.g. Pharmacy) '
                                        'in preferred categories — Cashier/Billing alone are skills, not a type.'
                                    : 'No workers in this filter right now.',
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
                              itemCount: visible.length,
                              separatorBuilder: (_, __) =>
                                  const SizedBox(height: 12),
                              itemBuilder: (context, index) {
                                final worker = visible[index];
                                return _NearbyWorkerCard(
                                  worker: worker,
                                  onOpenDetails: () => _openDetails(worker),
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

class _NearbyWorkerCard extends StatelessWidget {
  const _NearbyWorkerCard({
    required this.worker,
    required this.onOpenDetails,
    required this.onRequest,
    required this.onCancel,
  });

  final NearbyWorker worker;
  final VoidCallback onOpenDetails;
  final VoidCallback onRequest;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final filled = worker.ratingAvg.round().clamp(0, 5);
    final matchLabel = worker.roleHeadline;
    final matchColor =
        worker.categoryMatch ? AppColors.success : AppColors.textSecondary;
    final pending = worker.invitePending;

    return Material(
      color: AppColors.card,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onOpenDetails,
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
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: matchColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      matchLabel,
                      style: GoogleFonts.dmSans(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: matchColor,
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  Icon(
                    Icons.chevron_right,
                    color: AppColors.textSecondary.withValues(alpha: 0.7),
                  ),
                ],
              ),
              if (worker.skillsSummary.isNotEmpty) ...[
                const SizedBox(height: 6),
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
                '${worker.distanceKm.toStringAsFixed(1)} km · ETA ${worker.etaMinutes} min',
                style: GoogleFonts.dmSans(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 6),
              Text(
                '${'★' * filled}${'☆' * (5 - filled)} ${worker.ratingAvg.toStringAsFixed(1)}',
                style: GoogleFonts.dmSans(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 12),
              if (pending) ...[
                const SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: null,
                    child: Text('Sent'),
                  ),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    onPressed: onCancel,
                    child: const Text('Cancel'),
                  ),
                ),
              ] else if (worker.inviteDeclined) ...[
                const SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: null,
                    child: Text('Declined'),
                  ),
                ),
              ] else ...[
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: onRequest,
                    child: const Text('Request'),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
