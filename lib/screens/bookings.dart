import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../core/theme/app_colors.dart';
import '../models/app_user.dart';
import '../models/booking.dart';
import '../providers/auth_provider.dart';
import '../providers/booking_provider.dart';
import '../routing/app_routes.dart';
import '../widgets/status_badge.dart';
import 'screen_scaffold.dart';

class BookingsScreen extends StatefulWidget {
  const BookingsScreen({super.key});

  @override
  State<BookingsScreen> createState() => _BookingsScreenState();
}

class _BookingsScreenState extends State<BookingsScreen> {
  bool _initialized = false;
  int _segment = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;
    final String? uid = context.read<AuthProvider>().currentUser?.uid;
    if (uid != null) {
      context.read<BookingProvider>().watchStudentBookings(uid);
    }
  }

  @override
  Widget build(BuildContext context) {
    final List<Booking> bookings = context
        .select<BookingProvider, List<Booking>>(
          (BookingProvider provider) => provider.bookings,
        );
    final AppUser? user = context.select<AuthProvider, AppUser?>(
      (AuthProvider provider) => provider.currentUser,
    );
    final List<Booking> upcoming =
        bookings.where((Booking b) => b.isUpcoming).toList(growable: false)
          ..sort((a, b) => a.slotStart.compareTo(b.slotStart));
    final List<Booking> past =
        bookings.where((Booking b) => !b.isUpcoming).toList(growable: false)
          ..sort((a, b) => b.slotStart.compareTo(a.slotStart));
    final List<Booking> visible = _segment == 0 ? upcoming : past;
    final TextTheme text = Theme.of(context).textTheme;

    return ScreenScaffold(
      title: 'My bookings',
      subtitle: user == null
          ? 'Sign in to see your sessions.'
          : 'All your sessions in one place.',
      showBack: false,
      body: bookings.isEmpty
          ? const EmptyHint(
              message: 'No bookings yet. Browse tutors to get started.',
              icon: Icons.calendar_month_outlined,
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                _SegmentedControl(
                  leftLabel: 'Upcoming',
                  rightLabel: 'Past',
                  selected: _segment,
                  onChanged: (int value) => setState(() => _segment = value),
                ),
                const SizedBox(height: 14),
                Expanded(
                  child: visible.isEmpty
                      ? EmptyHint(
                          icon: Icons.event_busy_outlined,
                          title: _segment == 0
                              ? 'No upcoming sessions'
                              : 'No past sessions',
                          message: _segment == 0
                              ? 'When you book a tutor, it will show up here.'
                              : 'Completed and cancelled sessions will appear here.',
                        )
                      : ListView.separated(
                          itemCount: visible.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: 10),
                          itemBuilder: (BuildContext context, int index) {
                            return _BookingRow(booking: visible[index]);
                          },
                        ),
                ),
                if (_segment == 1 && past.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      '${past.length} past session${past.length == 1 ? '' : 's'}',
                      style: text.bodySmall?.copyWith(color: AppColors.muted),
                    ),
                  ),
              ],
            ),
    );
  }
}

class _SegmentedControl extends StatelessWidget {
  const _SegmentedControl({
    required this.leftLabel,
    required this.rightLabel,
    required this.selected,
    required this.onChanged,
  });

  final String leftLabel;
  final String rightLabel;
  final int selected;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.cardAlt,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: <Widget>[
          _Segment(
            label: leftLabel,
            selected: selected == 0,
            onTap: () => onChanged(0),
          ),
          _Segment(
            label: rightLabel,
            selected: selected == 1,
            onTap: () => onChanged(1),
          ),
        ],
      ),
    );
  }
}

class _Segment extends StatelessWidget {
  const _Segment({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: selected ? AppColors.card : AppColors.transparent,
            borderRadius: BorderRadius.circular(999),
            border: selected
                ? Border.all(color: AppColors.borderSoft)
                : Border.all(color: AppColors.transparent),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: selected ? AppColors.ink : AppColors.muted,
            ),
          ),
        ),
      ),
    );
  }
}

class _BookingRow extends StatelessWidget {
  const _BookingRow({required this.booking});

  final Booking booking;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    final DateTime now = DateTime.now();
    final bool isToday =
        booking.slotStart.year == now.year &&
        booking.slotStart.month == now.month &&
        booking.slotStart.day == now.day;
    final Color dateBg = booking.isCancelled
        ? AppColors.cardAlt
        : isToday
        ? AppColors.ochreSoft
        : booking.isUpcoming
        ? AppColors.cardAlt
        : AppColors.cardAlt;
    final Color dateFg = booking.isCancelled
        ? AppColors.muted
        : isToday
        ? AppColors.ochre
        : AppColors.inkSoft;
    final double contentOpacity = booking.isCancelled ? 0.72 : 1.0;

    return InkWell(
      onTap: () =>
          Navigator.of(context)
              .pushNamed(AppRoutes.bookingDetail, arguments: booking),
      borderRadius: BorderRadius.circular(16),
      child: SectionCard(
        child: Opacity(
          opacity: contentOpacity,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Container(
                width: 44,
                padding: const EdgeInsets.symmetric(vertical: 8),
                decoration: BoxDecoration(
                  color: dateBg,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text(
                      DateFormat('d').format(booking.slotStart),
                      style: text.titleMedium?.copyWith(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: dateFg,
                      ),
                    ),
                    Text(
                      DateFormat('MMM').format(booking.slotStart).toUpperCase(),
                      style: text.labelSmall?.copyWith(
                        fontSize: 9,
                        fontWeight: FontWeight.w600,
                        color: dateFg,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      '${booking.subject} with ${booking.tutorName}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: text.titleMedium?.copyWith(color: AppColors.ink),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      DateFormat('h:mm a').format(booking.slotStart),
                      style: text.bodySmall?.copyWith(
                        fontSize: 11,
                        color: AppColors.muted,
                      ),
                    ),
                    if (booking.isCancelled ||
                        booking.isRescheduled) ...<Widget>[
                      const SizedBox(height: 4),
                      Text(
                        booking.isCancelled
                            ? booking.cancellationSummary
                            : booking.rescheduleSummary,
                        style: text.bodySmall?.copyWith(
                          fontSize: 11,
                          color: AppColors.muted,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              StatusBadge.fromStatus(booking.status.value),
            ],
          ),
        ),
      ),
    );
  }
}
