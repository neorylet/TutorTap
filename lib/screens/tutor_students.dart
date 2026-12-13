import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme/app_colors.dart';
import '../core/utils/pluralize.dart';
import '../models/assignment.dart';
import '../models/booking.dart';
import '../providers/auth_provider.dart';
import '../routing/app_routes.dart';
import '../services/firestore_service.dart';
import 'screen_scaffold.dart';

class TutorStudentsScreen extends StatefulWidget {
  const TutorStudentsScreen({super.key});

  @override
  State<TutorStudentsScreen> createState() => _TutorStudentsScreenState();
}

class _TutorStudentsScreenState extends State<TutorStudentsScreen> {
  StreamSubscription<List<Booking>>? _bookingsSubscription;
  StreamSubscription<List<Assignment>>? _assignmentsSubscription;
  List<Booking> _bookings = <Booking>[];
  List<Assignment> _assignments = <Assignment>[];
  bool _initialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;
    final String? uid = context.read<AuthProvider>().currentUser?.uid;
    if (uid == null) return;
    _bookingsSubscription = context
        .read<FirestoreService>()
        .watchBookingsForTutor(uid)
        .listen(
          (List<Booking> bookings) {
            if (mounted) setState(() => _bookings = bookings);
          },
          onError: (Object error) {
            debugPrint('[STREAM] tutor_students bookings failed: $error');
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (!mounted) return;
              setState(() {
                _bookings = <Booking>[];
              });
            });
          },
        );
    _assignmentsSubscription = context
        .read<FirestoreService>()
        .watchAssignmentsForTutor(uid)
        .listen(
          (List<Assignment> assignments) {
            if (mounted) setState(() => _assignments = assignments);
          },
          onError: (Object error) {
            debugPrint('[STREAM] tutor_students assignments failed: $error');
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (!mounted) return;
              setState(() {
                _assignments = <Assignment>[];
              });
            });
          },
        );
  }

  @override
  void dispose() {
    _bookingsSubscription?.cancel();
    _assignmentsSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    final Map<String, String> students = <String, String>{};
    for (final Booking booking in _bookings) {
      students.putIfAbsent(booking.studentId, () => booking.studentName);
    }
    // One clock reading per build keeps every row consistent within a frame.
    final DateTime now = DateTime.now();

    return ScreenScaffold(
      title: 'Students',
      subtitle: 'People you have taught on TutorTap.',
      showBack: false,
      body: students.isEmpty
          ? const EmptyHint(
              message: 'No students yet.',
              icon: Icons.groups_outlined,
            )
          : ListView(
              children: students.entries
                  .map((MapEntry<String, String> entry) {
                    final int completed = _bookings
                        .where(
                          (Booking booking) =>
                              booking.studentId == entry.key &&
                              booking.isCompleted,
                        )
                        .length;
                    final int due = _assignments
                        .where(
                          (Assignment assignment) =>
                              assignment.studentId == entry.key &&
                              assignment.status != AssignmentStatus.graded &&
                              !assignment.dueDate.isBefore(now),
                        )
                        .length;
                    final List<String> parts = <String>[
                      if (completed > 0) '$completed completed',
                      if (due > 0) '$due ${pluralize(due, 'assignment')} due',
                    ];
                    final String meta = parts.isEmpty
                        ? 'No activity yet'
                        : parts.join(' · ');
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: InkWell(
                        onTap: () => Navigator.of(context).pushNamed(
                          AppRoutes.studentDetail,
                          arguments: <String, dynamic>{
                            'studentId': entry.key,
                            'studentName': entry.value,
                          },
                        ),
                        borderRadius: BorderRadius.circular(16),
                        child: SectionCard(
                          child: Row(
                            children: <Widget>[
                              CircleAvatar(
                                child: Text(
                                  entry.value.isEmpty
                                      ? '?'
                                      : entry.value
                                            .substring(0, 1)
                                            .toUpperCase(),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: <Widget>[
                                    Text(entry.value),
                                    const SizedBox(height: 2),
                                    Text(
                                      meta,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: text.bodySmall?.copyWith(
                                        fontSize: 11,
                                        color: AppColors.muted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const Icon(Icons.chevron_right),
                            ],
                          ),
                        ),
                      ),
                    );
                  })
                  .toList(growable: false),
            ),
    );
  }
}
