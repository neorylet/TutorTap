import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../onboarding_motion.dart';
import '../onboarding_page.dart';

class FindTutorPage extends StatelessWidget {
  const FindTutorPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const OnboardingPage(
      eyebrow: 'Find your tutor',
      title: 'Learn from people who get you.',
      body: 'Browse verified tutors by subject, level and availability, and book a lesson in seconds.',
      art: _FindTutorArt(),
    );
  }
}

class _FindTutorArt extends StatefulWidget {
  const _FindTutorArt();

  @override
  State<_FindTutorArt> createState() => _FindTutorArtState();
}

class _FindTutorArtState extends State<_FindTutorArt>
    with TickerProviderStateMixin, PageActivityMixin<_FindTutorArt> {
  late final AnimationController _intro;
  late final AnimationController _float;

  @override
  void initState() {
    super.initState();
    _intro = AnimationController(
      vsync: this,
      duration: OnboardingMotion.fanIntro,
    );
    _float = AnimationController(
      vsync: this,
      duration: OnboardingMotion.floatFan,
    );
  }

  @override
  void onPageActivated() {
    if (reduceMotion) {
      _intro.value = 1;
      _float.stop();
    } else {
      _intro
        ..reset()
        ..forward();
      _float.repeat();
    }
  }

  @override
  void onPageSettledAway() {
    if (!reduceMotion) _float.stop();
  }

  @override
  void dispose() {
    _intro.dispose();
    _float.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge(<Listenable>[_intro, _float]),
      builder: (BuildContext context, Widget? child) {
        final double t = _intro.value;
        final double float = _float.value;
        final double bob = (float < 0.5 ? float : 1 - float) * 2 * 6 - 3;
        return Center(
          child: Transform.translate(
            offset: Offset(0, bob),
            child: LayoutBuilder(
              builder: (BuildContext context, BoxConstraints constraints) {
                final double w = constraints.maxWidth;
                final double cardWidth = (w * 0.76)
                    .clamp(180.0, 260.0)
                    .toDouble();
                return SizedBox(
                  width: w,
                  height: cardWidth * 1.1,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: <Widget>[
                      for (int i = 0; i < 3; i++)
                        _fanCard(i, t, float, w, cardWidth),
                    ],
                  ),
                );
              },
            ),
          ),
        );
      },
    );
  }

  Widget _fanCard(int i, double t, double float, double w, double cardWidth) {
    final double start = 0.15 + i * 0.18;
    final double enter = OnboardingMotion.stage(
      t,
      (start * OnboardingMotion.fanIntro.inMilliseconds).round(),
      700,
      OnboardingMotion.fanIntro.inMilliseconds,
    );
    final double eased = Curves.easeOutCubic.transform(enter);
    final double bob =
        (float < 0.5 ? float : 1 - float) * 2 * (4 + i * 2) - (4 + i * 2);

    const List<double> xFractions = <double>[0.10, 0.50, 0.90];
    const List<double> topFractions = <double>[0.30, -0.05, 0.30];
    const List<double> rots = <double>[-0.10, 0.0, 0.10];

    final double desiredLeft = xFractions[i] * w - cardWidth / 2;
    final double left = desiredLeft.clamp(0.0, w - cardWidth).toDouble();
    final double boxHeight = cardWidth * 1.1;

    return Positioned(
      left: left,
      top: topFractions[i] * boxHeight,
      child: Opacity(
        opacity: eased,
        child: Transform.translate(
          offset: Offset((1 - eased) * 40, (1 - eased) * 30 + bob),
          child: Transform.rotate(
            angle: rots[i],
            child: _TutorPreviewCard(index: i, width: cardWidth),
          ),
        ),
      ),
    );
  }
}

class _TutorPreviewCard extends StatelessWidget {
  const _TutorPreviewCard({required this.index, required this.width});

  final int index;
  final double width;

  static const List<String> _names = <String>['Amara', 'Daniel', 'Lena'];
  static const List<String> _subjects = <String>[
    'Mathematics',
    'English',
    'Physics',
  ];
  static const List<String> _ratings = <String>['4.9', '4.8', '5.0'];
  static const List<Color> _tints = <Color>[
    AppColors.forestSoft,
    AppColors.ochreSoft,
    AppColors.cardAlt,
  ];

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    return Container(
      width: width,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: AppColors.border),
        boxShadow: OnboardingStyle.soft,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: _tints[index],
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.person_rounded,
                  color: AppColors.forest,
                  size: 24,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      _names[index],
                      style: text.titleMedium?.copyWith(
                        color: AppColors.ink,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      _subjects[index],
                      style: text.bodySmall?.copyWith(color: AppColors.muted),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm,
                  vertical: 2,
                ),
                decoration: BoxDecoration(
                  color: AppColors.forestSoft,
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    const Icon(
                      Icons.star_rounded,
                      size: 12,
                      color: AppColors.ochre,
                    ),
                    const SizedBox(width: 2),
                    Text(
                      _ratings[index],
                      style: text.labelSmall?.copyWith(
                        color: AppColors.forest,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: <Widget>[
              _chip('Verified', Icons.verified_rounded, AppColors.forest),
              const SizedBox(width: AppSpacing.xs),
              _chip('Available today', Icons.schedule_rounded, AppColors.muted),
            ],
          ),
        ],
      ),
    );
  }

  Widget _chip(String label, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: 4,
      ),
      decoration: BoxDecoration(
        color: AppColors.page,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, size: 12, color: color),
          const SizedBox(width: 4),
          Text(label, style: TextStyle(fontSize: 11, color: color)),
        ],
      ),
    );
  }
}
