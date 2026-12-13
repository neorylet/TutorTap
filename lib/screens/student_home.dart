import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../core/theme/app_colors.dart';
import '../core/theme/app_tokens.dart';
import '../core/utils/pluralize.dart';
import '../models/app_user.dart';
import '../models/assignment.dart';
import '../models/booking.dart';
import '../models/tutor_profile.dart';
import '../providers/auth_provider.dart';
import '../providers/booking_provider.dart';
import '../providers/catalog_provider.dart';
import '../providers/chat_provider.dart';
import '../providers/classroom_provider.dart';
import '../routing/app_routes.dart';
import '../widgets/stat_tile.dart';
import '../widgets/tutor_card.dart';
import 'screen_scaffold.dart';

class StudentHomeScreen extends StatefulWidget {
  const StudentHomeScreen({super.key});

  @override
  State<StudentHomeScreen> createState() => _StudentHomeScreenState();
}

class _StudentHomeScreenState extends State<StudentHomeScreen> {
  bool _initialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;
    context.read<CatalogProvider>().loadInitial();
    final String? uid = context.read<AuthProvider>().currentUser?.uid;
    if (uid != null) {
      context.read<BookingProvider>().watchStudentBookings(uid);
      context.read<ClassroomProvider>().watchStudentAssignments(uid);
      context.read<ChatProvider>().watchChats(uid);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppUser? user = context.select<AuthProvider, AppUser?>(
      (AuthProvider provider) => provider.currentUser,
    );
    final List<TutorProfile> tutors = context
        .select<CatalogProvider, List<TutorProfile>>(
          (CatalogProvider provider) => provider.tutors,
        );
    final bool isLoading = context.select<CatalogProvider, bool>(
      (CatalogProvider provider) => provider.isLoading,
    );
    final List<Booking> bookings = context
        .select<BookingProvider, List<Booking>>(
          (BookingProvider provider) => provider.bookings,
        );
    final List<Assignment> assignments = context
        .select<ClassroomProvider, List<Assignment>>(
          (ClassroomProvider provider) => provider.assignments,
        );
    final int unreadChatCount = context.select<ChatProvider, int>(
      (ChatProvider provider) => provider.unreadChatCount,
    );
    final TextTheme text = Theme.of(context).textTheme;
    final DateTime now = DateTime.now();
    final DateTime todayDate = DateTime(now.year, now.month, now.day);
    final List<Booking> today =
        bookings
            .where(
              (Booking b) =>
                  b.slotStart.year == now.year &&
                  b.slotStart.month == now.month &&
                  b.slotStart.day == now.day &&
                  !b.isCancelled,
            )
            .toList()
          ..sort((Booking a, Booking b) => a.slotStart.compareTo(b.slotStart));
    final List<Booking> cancelledToday =
        bookings
            .where(
              (Booking b) =>
                  b.slotStart.year == now.year &&
                  b.slotStart.month == now.month &&
                  b.slotStart.day == now.day &&
                  b.isCancelled,
            )
            .toList()
          ..sort((Booking a, Booking b) => a.slotStart.compareTo(b.slotStart));
    final List<Booking> upcoming =
        bookings.where((Booking b) => b.isUpcoming).toList()
          ..sort((Booking a, Booking b) => a.slotStart.compareTo(b.slotStart));
    final int completed = bookings.where((Booking b) => b.isCompleted).length;
    final double hours = bookings
        .where((Booking b) => b.isCompleted || b.isUpcoming)
        .fold<double>(
          0,
          (double sum, Booking b) =>
              sum + b.slotEnd.difference(b.slotStart).inMinutes / 60.0,
        );
    final String hoursValue = hours == hours.roundToDouble()
        ? '${hours.toInt()}'
        : hours.toStringAsFixed(1);
    final List<Assignment> dueSoon =
        assignments.where((Assignment a) {
          if (a.status == AssignmentStatus.graded) return false;
          final DateTime local = a.dueDate.toLocal();
          final DateTime due = DateTime(local.year, local.month, local.day);
          final int days = due.difference(todayDate).inDays;
          return days <= 7 && days >= -14;
        }).toList()..sort(
          (Assignment a, Assignment b) => a.dueDate.compareTo(b.dueDate),
        );
    final List<Assignment> dueSoonVisible = dueSoon.take(2).toList();
    final DateTime weekStart = todayDate.subtract(
      Duration(days: todayDate.weekday - 1),
    );
    final List<DateTime> weekDays = List<DateTime>.generate(
      7,
      (int i) => weekStart.add(Duration(days: i)),
    );
    final List<int> weekSessionCounts = List<int>.filled(7, 0);
    for (final Booking booking in bookings) {
      if (booking.isCancelled) continue;
      final DateTime local = booking.slotStart.toLocal();
      final DateTime day = DateTime(local.year, local.month, local.day);
      final int diff = day.difference(weekStart).inDays;
      if (diff >= 0 && diff < 7) weekSessionCounts[diff] += 1;
    }

    final String greeting;
    if (today.isNotEmpty) {
      greeting =
          'You have ${today.length} ${pluralize(today.length, 'session')} today';
    } else if (cancelledToday.isNotEmpty) {
      greeting = 'Your session today was cancelled.';
    } else if (bookings.isEmpty) {
      greeting = 'Nothing booked yet \u2014 find your first tutor.';
    } else if (upcoming.isEmpty) {
      greeting = 'No sessions today \u2014 book your next one.';
    } else {
      greeting = 'No sessions today. A good day to plan ahead.';
    }

    return ScreenScaffold(
      showBack: false,
      showAppBar: false,
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        'Hi, ${user?.displayName.split(' ').first ?? 'there'}',
                        style: text.headlineMedium?.copyWith(
                          fontSize: 20,
                          fontWeight: FontWeight.w600,
                          color: AppColors.ink,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        greeting,
                        style: text.bodySmall?.copyWith(
                          fontSize: 11.5,
                          color: AppColors.muted,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                _CircleActionButton(
                  icon: Icons.chat_bubble_outline,
                  showBadge: unreadChatCount > 0,
                  onPressed: () =>
                      Navigator.of(context).pushNamed(AppRoutes.chats),
                ),
                const SizedBox(width: 8),
                _CircleActionButton(
                  icon: Icons.search_outlined,
                  onPressed: () =>
                      Navigator.of(context).pushNamed(AppRoutes.browse),
                ),
              ],
            ),
            const SizedBox(height: 18),
            if (upcoming.isNotEmpty)
              _NextSessionCard(bookings: upcoming.take(2).toList())
            else
              _EmptyCard(
                tint: const SubjectTint(
                  bg: AppColors.ochreSoft,
                  fg: AppColors.ochre,
                ),
                icon: Icons.event_available_outlined,
                text: 'No sessions booked yet.',
                hint: 'Pick a tutor and grab a slot.',
                actionLabel: 'Browse',
                onAction: () =>
                    Navigator.of(context).pushNamed(AppRoutes.browse),
              ),
            const SizedBox(height: 16),
            Row(
              children: <Widget>[
                Expanded(
                  child: StatTile(
                    icon: Icons.calendar_month_outlined,
                    tint: AppColors.subjectTint('science'),
                    value: '${bookings.length}',
                    label: 'Sessions booked',
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: StatTile(
                    icon: Icons.schedule_outlined,
                    tint: const SubjectTint(
                      bg: AppColors.ochreSoft,
                      fg: AppColors.ochre,
                    ),
                    value: '${upcoming.length}',
                    label: 'Upcoming',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: <Widget>[
                Expanded(
                  child: StatTile(
                    icon: Icons.check_circle_outline_rounded,
                    tint: AppColors.subjectTint('math'),
                    value: '$completed',
                    label: 'Completed',
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: StatTile(
                    icon: Icons.timelapse_outlined,
                    tint: AppColors.subjectTint('english'),
                    value: hoursValue,
                    label: 'Hours',
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            _WeekStrip(
              days: weekDays,
              sessionCounts: weekSessionCounts,
              today: todayDate,
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: <Widget>[
                Text('Due soon', style: text.titleLarge),
                TextButton(
                  onPressed: () =>
                      Navigator.of(context)
                          .pushNamed(AppRoutes.studentClassroom),
                  child: const Text('See all'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (dueSoonVisible.isEmpty)
              _EmptyCard(
                tint: const SubjectTint(
                  bg: AppColors.forestSoft,
                  fg: AppColors.forest,
                ),
                icon: Icons.menu_book_outlined,
                text: 'Nothing due this week.',
                hint: 'Assignments from your tutors land here.',
              )
            else
              for (int i = 0; i < dueSoonVisible.length; i++) ...<Widget>[
                _DueSoonRow(assignment: dueSoonVisible[i], now: todayDate),
                if (i != dueSoonVisible.length - 1) const SizedBox(height: 8),
              ],
            const SizedBox(height: 20),
            if (isLoading && tutors.isEmpty)
              const Center(
                child: Padding(
                  padding: EdgeInsets.symmetric(vertical: 24),
                  child: CircularProgressIndicator(),
                ),
              )
            else if (tutors.isNotEmpty) ...<Widget>[
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: <Widget>[
                  Text('Tutors for you', style: text.titleLarge),
                  TextButton(
                    onPressed: () =>
                        Navigator.of(context).pushNamed(AppRoutes.browse),
                    child: const Text('See all'),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 140,
                child: ShaderMask(
                  blendMode: BlendMode.dstIn,
                  shaderCallback: (Rect bounds) {
                    return const LinearGradient(
                      begin: Alignment.centerLeft,
                      end: Alignment.centerRight,
                      colors: <Color>[
                        AppColors.page,
                        AppColors.page,
                        AppColors.transparent,
                      ],
                      stops: <double>[0.0, 0.86, 1.0],
                    ).createShader(bounds);
                  },
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.only(right: 18),
                    itemCount: tutors.take(6).length,
                    separatorBuilder: (_, _) => const SizedBox(width: 10),
                    itemBuilder: (BuildContext context, int index) {
                      final TutorProfile tutor = tutors[index];
                      return SizedBox(
                        width: 156,
                        child: TutorCard(
                          tutor: tutor,
                          compact: true,
                          onTap: () => Navigator.of(context).pushNamed(
                            AppRoutes.tutorProfile,
                            arguments: tutor.uid,
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _CircleActionButton extends StatelessWidget {
  const _CircleActionButton({
    required this.icon,
    required this.onPressed,
    this.showBadge = false,
  });

  final IconData icon;
  final VoidCallback onPressed;
  final bool showBadge;

  @override
  Widget build(BuildContext context) {
    final Widget button = SizedBox(
      width: 36,
      height: 36,
      child: Material(
        color: AppColors.card,
        shape: const CircleBorder(side: BorderSide(color: AppColors.border)),
        child: InkWell(
          onTap: onPressed,
          customBorder: const CircleBorder(),
          child: Icon(icon, size: 18, color: AppColors.ink),
        ),
      ),
    );
    if (!showBadge) return button;
    return Stack(
      clipBehavior: Clip.none,
      children: <Widget>[
        button,
        Positioned(
          top: -1,
          right: -1,
          child: Container(
            width: 9,
            height: 9,
            decoration: BoxDecoration(
              color: AppColors.forest,
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.page, width: 1.5),
            ),
          ),
        ),
      ],
    );
  }
}

class _NextSessionCard extends StatelessWidget {
  const _NextSessionCard({required this.bookings});

  final List<Booking> bookings;

  @override
  Widget build(BuildContext context) {
    final List<Booking> visible = bookings.take(2).toList();
    return SectionCard(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          for (int i = 0; i < visible.length; i++) ...<Widget>[
            _NextSessionRow(booking: visible[i], showJoin: i == 0),
            if (i != visible.length - 1)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 10),
                child: Divider(height: 1, color: AppColors.border),
              ),
          ],
        ],
      ),
    );
  }
}

class _NextSessionRow extends StatelessWidget {
  const _NextSessionRow({required this.booking, required this.showJoin});

  final Booking booking;
  final bool showJoin;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    final DateTime now = DateTime.now();
    final Duration diff = booking.slotStart.difference(now);
    final String when = diff.isNegative
        ? 'Now'
        : diff.inMinutes < 60
        ? 'in ${diff.inMinutes} min'
        : diff.inHours < 24
        ? 'in ${diff.inHours} hr${diff.inHours == 1 ? '' : 's'}'
        : DateFormat('EEE, d MMM').format(booking.slotStart);

    final Widget row = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Container(
          width: 44,
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: AppColors.ochreSoft,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                DateFormat('d').format(booking.slotStart),
                style: text.titleMedium?.copyWith(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.ochre,
                ),
              ),
              Text(
                DateFormat('MMM').format(booking.slotStart).toUpperCase(),
                style: text.labelSmall?.copyWith(
                  fontSize: 9,
                  fontWeight: FontWeight.w600,
                  color: AppColors.ochre,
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
                '${DateFormat('h:mm a').format(booking.slotStart)} \u00B7 $when',
                style: text.bodySmall?.copyWith(
                  fontSize: 11,
                  color: AppColors.muted,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        if (showJoin)
          SizedBox(
            height: 34,
            child: FilledButton(
              onPressed: () =>
                  Navigator.of(context)
                      .pushNamed(AppRoutes.bookingDetail, arguments: booking),
              style: FilledButton.styleFrom(
                minimumSize: const Size(0, 34),
                padding: const EdgeInsets.symmetric(horizontal: 14),
                textStyle: text.labelMedium?.copyWith(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
              child: const Text('Join'),
            ),
          )
        else
          const Icon(Icons.chevron_right, size: 18, color: AppColors.faint),
      ],
    );

    if (showJoin) return row;
    return InkWell(
      onTap: () =>
          Navigator.of(context)
              .pushNamed(AppRoutes.bookingDetail, arguments: booking),
      borderRadius: BorderRadius.circular(10),
      child: row,
    );
  }
}

class _DueSoonRow extends StatelessWidget {
  const _DueSoonRow({required this.assignment, required this.now});

  final Assignment assignment;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    final DateTime local = assignment.dueDate.toLocal();
    final DateTime due = DateTime(local.year, local.month, local.day);
    final int dayDelta = due.difference(now).inDays;
    final String dueText;
    final Color dueColor;
    if (dayDelta == 0) {
      dueText = 'due today';
      dueColor = AppColors.ochre;
    } else if (dayDelta < 0) {
      final int daysAgo = dayDelta.abs();
      dueText = 'overdue \u00B7 $daysAgo day${daysAgo == 1 ? '' : 's'} ago';
      dueColor = AppColors.danger;
    } else {
      dueText = 'due ${DateFormat('EEE, d MMM').format(local)}';
      dueColor = AppColors.muted;
    }

    return SectionCard(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 10),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.lg),
          onTap: () =>
              Navigator.of(context)
                  .pushNamed(AppRoutes.assignment, arguments: assignment),
          child: Row(
            children: <Widget>[
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: AppColors.forestSoft,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.menu_book_outlined,
                  size: 18,
                  color: AppColors.forest,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      assignment.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: text.bodyMedium?.copyWith(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.ink,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      dueText,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: text.bodySmall?.copyWith(
                        fontSize: 11,
                        color: dueColor,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const Icon(Icons.chevron_right, size: 18, color: AppColors.faint),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyCard extends StatelessWidget {
  const _EmptyCard({
    required this.tint,
    required this.icon,
    required this.text,
    required this.hint,
    this.actionLabel,
    this.onAction,
  });

  final SubjectTint tint;
  final IconData icon;
  final String text;
  final String hint;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final TextTheme textStyle = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.card,
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: <Widget>[
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: tint.bg,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 17, color: tint.fg),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  text,
                  style: textStyle.bodyMedium?.copyWith(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  hint,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textStyle.bodySmall?.copyWith(
                    fontSize: 11,
                    color: AppColors.muted,
                  ),
                ),
              ],
            ),
          ),
          if (actionLabel != null)
            TextButton(
              onPressed: onAction,
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                minimumSize: const Size(0, 32),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                textStyle: textStyle.labelMedium?.copyWith(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
              child: Text(actionLabel!),
            ),
        ],
      ),
    );
  }
}

class _WeekStrip extends StatelessWidget {
  const _WeekStrip({
    required this.days,
    required this.sessionCounts,
    required this.today,
  });

  final List<DateTime> days;
  final List<int> sessionCounts;
  final DateTime today;

  static const List<String> _weekdayLetters = <String>[
    'M',
    'T',
    'W',
    'T',
    'F',
    'S',
    'S',
  ];

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    return Row(
      children: <Widget>[
        for (int i = 0; i < days.length; i++)
          Expanded(
            child: _WeekDayCell(
              letter: _weekdayLetters[i],
              day: days[i],
              sessionCount: sessionCounts[i],
              isToday:
                  days[i].year == today.year &&
                  days[i].month == today.month &&
                  days[i].day == today.day,
              text: text,
            ),
          ),
      ],
    );
  }
}

class _WeekDayCell extends StatelessWidget {
  const _WeekDayCell({
    required this.letter,
    required this.day,
    required this.sessionCount,
    required this.isToday,
    required this.text,
  });

  final String letter;
  final DateTime day;
  final int sessionCount;
  final bool isToday;
  final TextTheme text;

  @override
  Widget build(BuildContext context) {
    final int shown = sessionCount > 3 ? 3 : sessionCount;
    final int extra = sessionCount - shown;
    return Container(
      height: 40,
      margin: const EdgeInsets.symmetric(horizontal: 2),
      decoration: BoxDecoration(
        color: isToday ? AppColors.forestSoft : AppColors.transparent,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: <Widget>[
          Text(
            letter,
            style: text.labelSmall?.copyWith(
              fontSize: 10,
              color: AppColors.muted,
            ),
          ),
          Text(
            '${day.day}',
            style: text.titleMedium?.copyWith(
              fontSize: 15,
              height: 1.1,
              fontWeight: isToday ? FontWeight.w700 : FontWeight.w600,
              color: isToday ? AppColors.forest : AppColors.ink,
            ),
          ),
          SizedBox(
            height: 8,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                for (int i = 0; i < shown; i++)
                  Container(
                    width: 5,
                    height: 5,
                    margin: const EdgeInsets.symmetric(horizontal: 1.5),
                    decoration: const BoxDecoration(
                      color: AppColors.forest,
                      shape: BoxShape.circle,
                    ),
                  ),
                if (extra > 0)
                  Text(
                    '+$extra',
                    style: text.labelSmall?.copyWith(
                      fontSize: 9,
                      color: AppColors.muted,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
