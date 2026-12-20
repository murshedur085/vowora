import 'package:flutter/material.dart';

import '../core/constants/vowora_constants.dart';
import '../core/theme/studio_theme.dart';

class VoworaAccessLayout extends StatelessWidget {
  const VoworaAccessLayout({super.key, required this.children, this.onBack});

  final List<Widget> children;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    return StudioPageTheme(
      child: Scaffold(
        body: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final showArtwork = constraints.maxWidth >= 900;
              final panel = Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(StudioTheme.gutter),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 460),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            if (onBack != null)
                              IconButton(
                                onPressed: onBack,
                                icon: const Icon(
                                  Icons.arrow_back_ios_new_rounded,
                                  size: 18,
                                ),
                                tooltip: 'Back',
                              ),
                            const _VoworaMark(size: 40),
                            const SizedBox(width: 10),
                            Flexible(
                              child: Text(
                                VoworaConstants.appName,
                                style: StudioTheme.heading(
                                  StudioTheme.ink,
                                  size: 23,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),
                        ...children,
                      ],
                    ),
                  ),
                ),
              );

              if (!showArtwork) return panel;
              return Row(
                children: [
                  const Expanded(
                    child: Padding(
                      padding: EdgeInsets.all(StudioTheme.gutter),
                      child: _VoworaArtwork(),
                    ),
                  ),
                  Expanded(child: panel),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class VoworaStartupLayout extends StatelessWidget {
  const VoworaStartupLayout({
    super.key,
    required this.animation,
    this.scale = const AlwaysStoppedAnimation(1.0),
  });

  final Animation<double> animation;
  final Animation<double> scale;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: StudioTheme.canvas,
      body: LayoutBuilder(
        builder: (context, constraints) {
          final landscape = constraints.maxWidth > constraints.maxHeight * 1.2;
          final branding = SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 22,
                ),
                child: FadeTransition(
                  opacity: Tween<double>(
                    begin: 0.76,
                    end: 1,
                  ).animate(animation),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 380),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        ScaleTransition(
                          scale: scale,
                          child: const _VoworaMark(size: 58, seal: true),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          VoworaConstants.appName,
                          textAlign: TextAlign.center,
                          style: StudioTheme.heading(
                            StudioTheme.ink,
                            size: constraints.maxWidth < 370 ? 36 : 44,
                          ).copyWith(letterSpacing: 3.8),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          VoworaConstants.appTaglineSingleLine,
                          textAlign: TextAlign.center,
                          style: StudioTheme.body(StudioTheme.muted, size: 13),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
          const photo = _StartupPhoto();

          return landscape
              ? Row(
                  children: [
                    const Expanded(flex: 5, child: photo),
                    Expanded(flex: 4, child: branding),
                  ],
                )
              : Column(
                  children: [
                    const Expanded(flex: 5, child: photo),
                    Expanded(flex: 3, child: branding),
                  ],
                );
        },
      ),
    );
  }
}

class _StartupPhoto extends StatelessWidget {
  const _StartupPhoto();

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        Image.asset(
          VoworaConstants.bgWeddingHero,
          fit: BoxFit.cover,
          alignment: const Alignment(0, -0.35),
          excludeFromSemantics: true,
          errorBuilder: (_, _, _) =>
              const ColoredBox(color: StudioTheme.accent),
        ),
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Color(0x24492E27),
                Colors.transparent,
                Color(0x60492E27),
              ],
            ),
          ),
        ),
        SafeArea(
          minimum: const EdgeInsets.all(14),
          child: DecoratedBox(
            decoration: BoxDecoration(
              border: Border.all(color: const Color(0x99F8EBD7)),
              borderRadius: BorderRadius.circular(StudioTheme.controlRadius),
            ),
          ),
        ),
      ],
    );
  }
}

class _VoworaArtwork extends StatelessWidget {
  const _VoworaArtwork();

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(StudioTheme.heroRadius),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            VoworaConstants.bgWeddingHero,
            fit: BoxFit.cover,
            excludeFromSemantics: true,
            errorBuilder: (_, _, _) =>
                const ColoredBox(color: StudioTheme.tint),
          ),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0x06492E27), Color(0xC4492E27)],
              ),
            ),
          ),
          Align(
            alignment: Alignment.bottomCenter,
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: StudioTheme.card(),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const _VoworaMark(size: 48),
                    const SizedBox(height: 8),
                    Text(
                      VoworaConstants.appName,
                      style: StudioTheme.heading(StudioTheme.ink, size: 30),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      VoworaConstants.appTaglineSingleLine,
                      style: StudioTheme.body(StudioTheme.muted),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _VoworaMark extends StatelessWidget {
  const _VoworaMark({required this.size, this.seal = false});

  final double size;
  final bool seal;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(seal ? size / 2 : 14),
          color: seal ? StudioTheme.accent : StudioTheme.tint,
          border: Border.all(color: StudioTheme.border),
        ),
        child: Text(
          'V',
          style: StudioTheme.heading(
            seal ? StudioTheme.surface : StudioTheme.accent,
            size: size * 0.62,
          ).copyWith(fontStyle: seal ? FontStyle.italic : FontStyle.normal),
        ),
      ),
    );
  }
}
