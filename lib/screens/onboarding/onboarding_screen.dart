import 'package:flutter/material.dart';

import '../../theme/app_spacing.dart';
import '../../theme/app_tokens.dart';
import '../../widgets/illustrations.dart';
import '../../widgets/primary_button.dart';

/// Simple data holder for the three intro pages.
class _OnboardingPageData {
  const _OnboardingPageData({
    required this.variant,
    required this.title,
    required this.text,
  });

  final int variant;
  final String title;
  final String text;
}

/// First-launch intro shown until the user taps Skip or Get started.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key, required this.onFinished});

  final VoidCallback onFinished;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  static const List<_OnboardingPageData> _pages = <_OnboardingPageData>[
    _OnboardingPageData(
      variant: 0,
      title: 'Build habits that stick',
      text: 'Small daily actions, tracked in one calm place.',
    ),
    _OnboardingPageData(
      variant: 1,
      title: 'Keep your streak alive',
      text: 'See your progress grow, one day at a time.',
    ),
    _OnboardingPageData(
      variant: 2,
      title: 'Habits are easier with company',
      text: 'Share a circle and climb the leaderboard together.',
    ),
  ];

  final PageController _pageController = PageController();
  int _currentPage = 0;

  @override
  void dispose() {
    // PageController allocates resources, so free it with the widget.
    _pageController.dispose();
    super.dispose();
  }

  bool get _isLastPage => _currentPage == _pages.length - 1;

  void _next() {
    if (_isLastPage) {
      widget.onFinished();
      return;
    }
    _pageController.nextPage(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppTokens tokens = context.tokens;
    final TextTheme textTheme = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: tokens.background,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Skip stays in the top-right corner, like a magazine page.
            SizedBox(
              height: 48,
              child: Align(
                alignment: Alignment.centerRight,
                child: Padding(
                  padding: const EdgeInsets.only(right: Gap.x12),
                  child: _isLastPage
                      ? null
                      : TextButton(
                          onPressed: widget.onFinished,
                          child: const Text('Skip'),
                        ),
                ),
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                itemCount: _pages.length,
                onPageChanged: (index) {
                  setState(() => _currentPage = index);
                },
                itemBuilder: (context, index) {
                  final _OnboardingPageData page = _pages[index];
                  return LayoutBuilder(
                    builder: (context, constraints) {
                      return SingleChildScrollView(
                        padding: const EdgeInsets.symmetric(
                          horizontal: Insets.screenH,
                        ),
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            minHeight: constraints.maxHeight,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              OnboardingIllustration(variant: page.variant),
                              const SizedBox(height: Gap.x32),
                              Text(page.title, style: textTheme.headlineMedium),
                              const SizedBox(height: Gap.x12),
                              Text(
                                page.text,
                                style: textTheme.bodyLarge?.copyWith(
                                  color: tokens.inkMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                Insets.screenH,
                Gap.x16,
                Insets.screenH,
                Gap.x24,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Progress dots sit bottom-left, matching the copy column.
                  Row(
                    children: List<Widget>.generate(_pages.length, (index) {
                      final bool active = index == _currentPage;
                      return AnimatedContainer(
                        duration: const Duration(milliseconds: 250),
                        curve: Curves.easeOutCubic,
                        margin: const EdgeInsets.only(right: Gap.x8),
                        width: active ? 24 : 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: active ? tokens.primary : tokens.border,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      );
                    }),
                  ),
                  const SizedBox(height: Gap.x20),
                  PrimaryButton(
                    label: _isLastPage ? 'Get started' : 'Next',
                    onPressed: _next,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
