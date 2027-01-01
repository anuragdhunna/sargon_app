import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hotel_manager/core/localization/app_language_cubit.dart';
import 'package:hotel_manager/core/localization/screen_guides.dart';
import 'package:hotel_manager/core/utils/voice_guide.dart';

/// Compact info + audio button that opens a localized screen guide sheet.
///
/// Offers instant language switching (`English` / `हिन्दी` / `ਪੰਜਾਬੀ`) and
/// 1-tap voice playback (defaults to Hindi for new staff onboarding).
class ScreenGuideButton extends StatelessWidget {
  /// Creates a [ScreenGuideButton] for the current GoRouter [route].
  const ScreenGuideButton({
    super.key,
    required this.route,
  });

  /// Current active route path used to resolve screen-specific help copy.
  final String route;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final background = colorScheme.primary;
    final foreground = colorScheme.onPrimary;
    const tooltipText = 'Screen Guide & Voice (HI/PA/EN)';

    return Semantics(
      button: true,
      label: tooltipText,
      child: Tooltip(
        message: tooltipText,
        child: BlocBuilder<AppLanguageCubit, AppLanguage>(
          builder: (context, lang) {
            final label = switch (lang) {
              AppLanguage.en => 'Guide',
              AppLanguage.hi => 'गाइड',
              AppLanguage.pa => 'ਗਾਈਡ',
            };

            return Material(
              color: background,
              elevation: 4,
              shadowColor: background.withValues(alpha: 0.45),
              shape: StadiumBorder(
                side: BorderSide(
                  color: foreground.withValues(alpha: 0.25),
                  width: 1,
                ),
              ),
              child: InkWell(
                customBorder: const StadiumBorder(),
                onTap: () => _openGuideSheet(context),
                child: SizedBox(
                  height: 40,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _SpeakerIcon(color: foreground, size: 16),
                        const SizedBox(width: 6),
                        Text(
                          label,
                          style: TextStyle(
                            color: foreground,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            height: 1.0,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  void _openGuideSheet(BuildContext context) {
    final langCubit = context.read<AppLanguageCubit>();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => BlocProvider.value(
        value: langCubit,
        child: _ScreenGuideSheet(route: route),
      ),
    ).whenComplete(stopVoiceGuide);
  }
}

class _ScreenGuideSheet extends StatefulWidget {
  const _ScreenGuideSheet({required this.route});

  final String route;

  @override
  State<_ScreenGuideSheet> createState() => _ScreenGuideSheetState();
}

class _ScreenGuideSheetState extends State<_ScreenGuideSheet> {
  bool _isSpeaking = false;
  bool _usedHindiFallback = false;

  @override
  void initState() {
    super.initState();
    primeVoiceGuide();
  }

  @override
  void dispose() {
    stopVoiceGuide();
    super.dispose();
  }

  void _toggleVoice(ScreenGuideBundle bundle, AppLanguage lang) {
    if (_isSpeaking) {
      stopVoiceGuide();
      setState(() {
        _isSpeaking = false;
        _usedHindiFallback = false;
      });
      return;
    }

    // Default to Hindi voice when English is selected, or match Hindi/Punjabi.
    final voiceLang = lang == AppLanguage.pa ? AppLanguage.pa : AppLanguage.hi;
    final script = bundle.forLanguage(voiceLang).speechScript;
    final hindiFallback = lang == AppLanguage.pa
        ? bundle.forLanguage(AppLanguage.hi).speechScript
        : null;

    setState(() {
      _isSpeaking = true;
      _usedHindiFallback = false;
    });

    final usedFallback = speakVoiceGuide(
      script,
      lang: voiceLang.localeCode,
      fallbackText: hindiFallback,
      fallbackLang: AppLanguage.hi.localeCode,
      onDone: () {
        if (mounted) {
          setState(() => _isSpeaking = false);
        }
      },
      onFallbackUsed: () {
        if (mounted && !_usedHindiFallback) {
          setState(() => _usedHindiFallback = true);
        }
      },
    );

    if (usedFallback && mounted && !_usedHindiFallback) {
      setState(() => _usedHindiFallback = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final bundle = getScreenGuide(widget.route);

    return BlocBuilder<AppLanguageCubit, AppLanguage>(
      builder: (context, lang) {
        final content = bundle.forLanguage(lang);
        final playLabel = _isSpeaking
            ? translateShellText('stopVoice', lang)
            : (lang == AppLanguage.en
                  ? translateShellText('playHindi', lang)
                  : translateShellText('playVoice', lang));

        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Icon(Icons.menu_book_rounded, color: colors.primary),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      content.title,
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              _LanguageChipBar(
                selected: lang,
                onSelected: (next) {
                  stopVoiceGuide();
                  setState(() {
                    _isSpeaking = false;
                    _usedHindiFallback = false;
                  });
                  context.read<AppLanguageCubit>().setLanguage(next);
                },
              ),
              const SizedBox(height: 14),
              FilledButton.icon(
                onPressed: () => _toggleVoice(bundle, lang),
                icon: _isSpeaking
                    ? const Icon(Icons.stop_circle_outlined)
                    : _SpeakerIcon(color: colors.onPrimary, size: 18),
                label: Text(playLabel),
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  backgroundColor: _isSpeaking ? colors.error : colors.primary,
                  foregroundColor: _isSpeaking
                      ? colors.onError
                      : colors.onPrimary,
                ),
              ),
              if (_usedHindiFallback) ...[
                const SizedBox(height: 6),
                Text(
                  'Playing in Hindi (Punjabi voice not installed on this browser)',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ],
              const SizedBox(height: 16),
              _GuideCard(
                icon: Icons.lightbulb_outline_rounded,
                title: translateShellText('whyNeeded', lang),
                child: Text(
                  content.why,
                  style: theme.textTheme.bodyMedium?.copyWith(height: 1.4),
                ),
              ),
              const SizedBox(height: 12),
              _GuideCard(
                icon: Icons.checklist_rounded,
                title: translateShellText('howToUse', lang),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (int i = 0; i < content.howTo.length; i++)
                      Padding(
                        padding: EdgeInsets.only(
                          bottom: i == content.howTo.length - 1 ? 0 : 8,
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            CircleAvatar(
                              radius: 10,
                              backgroundColor: colors.primaryContainer,
                              child: Text(
                                '${i + 1}',
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: colors.onPrimaryContainer,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                content.howTo[i],
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  height: 1.35,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _LanguageChipBar extends StatelessWidget {
  const _LanguageChipBar({
    required this.selected,
    required this.onSelected,
  });

  final AppLanguage selected;
  final ValueChanged<AppLanguage> onSelected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Row(
      children: [
        Text(
          '${translateShellText('language', selected)}:',
          style: theme.textTheme.labelLarge?.copyWith(
            color: colors.onSurfaceVariant,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Wrap(
            spacing: 8,
            runSpacing: 6,
            children: AppLanguage.values.map((lang) {
              final isSelected = lang == selected;
              return ChoiceChip(
                label: Text(lang.label),
                selected: isSelected,
                onSelected: (_) => onSelected(lang),
                visualDensity: VisualDensity.compact,
              );
            }).toList(),
          ),
        ),
      ],
    );
  }
}

class _GuideCard extends StatelessWidget {
  const _GuideCard({
    required this.icon,
    required this.title,
    required this.child,
  });

  final IconData icon;
  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.surfaceContainerHighest.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: colors.outlineVariant.withValues(alpha: 0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: colors.primary),
              const SizedBox(width: 8),
              Text(
                title,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          child,
        ],
      ),
    );
  }
}

/// Vector speaker icon immune to Flutter Web icon font tree-shaking.
class _SpeakerIcon extends StatelessWidget {
  const _SpeakerIcon({
    required this.color,
    this.size = 16,
  });

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.square(size),
      painter: _SpeakerIconPainter(color: color),
    );
  }
}

class _SpeakerIconPainter extends CustomPainter {
  const _SpeakerIconPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final bodyPaint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    final body = Path()
      ..moveTo(w * 0.10, h * 0.36)
      ..lineTo(w * 0.30, h * 0.36)
      ..lineTo(w * 0.56, h * 0.16)
      ..lineTo(w * 0.56, h * 0.84)
      ..lineTo(w * 0.30, h * 0.64)
      ..lineTo(w * 0.10, h * 0.64)
      ..close();
    canvas.drawPath(body, bodyPaint);

    final wavePaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.11
      ..strokeCap = StrokeCap.round;

    final innerWave = Rect.fromCenter(
      center: Offset(w * 0.58, h * 0.50),
      width: w * 0.32,
      height: h * 0.40,
    );
    final outerWave = Rect.fromCenter(
      center: Offset(w * 0.58, h * 0.50),
      width: w * 0.62,
      height: h * 0.72,
    );
    canvas
      ..drawArc(innerWave, -0.8, 1.6, false, wavePaint)
      ..drawArc(outerWave, -0.85, 1.7, false, wavePaint);
  }

  @override
  bool shouldRepaint(_SpeakerIconPainter oldDelegate) =>
      oldDelegate.color != color;
}
