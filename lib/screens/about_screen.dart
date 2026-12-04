import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../theme/app_theme.dart';
import '../utils/adaptive_layout.dart';
import '../widgets/book_cover.dart';
import '../widgets/motion_widgets.dart';

typedef ExternalUrlLauncher = Future<bool> Function(Uri uri);

/// About page showcasing developer profile, repository links, and app info.
/// 关于页面：展示作者主页、项目仓库链接与应用版本信息。
class AboutScreen extends StatefulWidget {
  const AboutScreen({super.key, this.onOpenUrl});

  /// Optional override for launching external links (useful in tests).
  /// 可选的外部链接打开回调（便于测试拦截验证）。
  final ExternalUrlLauncher? onOpenUrl;

  static const String appName = '漫阅 · Manhua Reader';
  static const String appVersion = 'v1.10.0';
  static const String githubName = '大鹏';
  static const String githubUsername = 'KongValley';
  static const String githubAvatarAsset = 'assets/images/github_avatar.jpg';
  static const String githubBio = "console.log('Hello World!');";
  static const String githubLocation = 'Ningbo, Zhejiang, China';
  static const int githubPublicRepos = 64;
  static const String githubProfileUrl = 'https://github.com/KongValley';
  static const String repoUrl = 'https://github.com/KongValley/manhua-reader';

  @override
  State<AboutScreen> createState() => _AboutScreenState();
}

class _AboutScreenState extends State<AboutScreen> {
  ScaffoldFeatureController<SnackBar, SnackBarClosedReason>? _activeSnackBar;
  bool _hasActiveSnackBar = false;

  void _showSnackBar(SnackBar snackBar) {
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger == null) return;
    messenger.hideCurrentSnackBar();
    final feature = messenger.showSnackBar(snackBar);
    _activeSnackBar = feature;
    if (!_hasActiveSnackBar) {
      setState(() => _hasActiveSnackBar = true);
    }
    feature.closed.whenComplete(() {
      if (!mounted || !identical(_activeSnackBar, feature)) return;
      _activeSnackBar = null;
      setState(() => _hasActiveSnackBar = false);
    });
  }

  void _dismissActiveSnackBar() {
    if (!_hasActiveSnackBar && _activeSnackBar == null) return;
    _activeSnackBar = null;
    if (_hasActiveSnackBar && mounted) {
      setState(() => _hasActiveSnackBar = false);
    }
    ScaffoldMessenger.maybeOf(context)?.clearSnackBars();
  }

  Future<void> _openExternalUrl({
    required String url,
    required String label,
  }) async {
    final uri = Uri.parse(url);
    var launched = false;
    try {
      if (widget.onOpenUrl != null) {
        launched = await widget.onOpenUrl!(uri);
      } else {
        launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
    } catch (_) {
      launched = false;
    }

    if (launched || !mounted) return;

    await Clipboard.setData(ClipboardData(text: url));
    if (!mounted) return;
    _showSnackBar(
      SnackBar(
        content: Text('无法直接打开$label，已复制链接：$url'),
        duration: const Duration(seconds: 3),
      ),
    );
  }

  Future<void> _copyLink({required String url, required String label}) async {
    await Clipboard.setData(ClipboardData(text: url));
    if (!mounted) return;
    _showSnackBar(
      SnackBar(
        content: Text('已复制$label：$url'),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  KeyEventResult _handleKeyEvent(KeyEvent event) {
    if (event is! KeyDownEvent ||
        event.logicalKey != LogicalKeyboardKey.escape) {
      return KeyEventResult.ignored;
    }

    if (_hasActiveSnackBar) {
      Tooltip.dismissAllToolTips();
      _dismissActiveSnackBar();
      return KeyEventResult.handled;
    }

    if (Tooltip.dismissAllToolTips()) {
      return KeyEventResult.handled;
    }

    Navigator.of(context).maybePop();
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final hPad = AdaptiveLayout.horizontalPadding(width);
    final bottomSafe = MediaQuery.paddingOf(context).bottom;

    return PopScope(
      canPop: !_hasActiveSnackBar,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          _dismissActiveSnackBar();
        }
      },
      child: FocusScope(
        autofocus: true,
        onKeyEvent: (_, event) => _handleKeyEvent(event),
        child: Scaffold(
          backgroundColor: AppColors.background,
          appBar: AppBar(
            title: const Text(
              '关于漫阅',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
            backgroundColor: AppColors.background,
            surfaceTintColor: Colors.transparent,
          ),
          body: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(hPad, 12, hPad, 28 + bottomSafe),
            physics: const BouncingScrollPhysics(),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    AnimatedEntrance(
                      child: _ProfileCard(
                        onOpenProfile: () => _openExternalUrl(
                          url: AboutScreen.githubProfileUrl,
                          label: 'GitHub 主页',
                        ),
                        onCopyProfile: () => _copyLink(
                          url: AboutScreen.githubProfileUrl,
                          label: 'GitHub 链接',
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    AnimatedEntrance(
                      delay: const Duration(milliseconds: 60),
                      child: _LinksCard(
                        onOpenProfile: () => _openExternalUrl(
                          url: AboutScreen.githubProfileUrl,
                          label: 'GitHub 主页',
                        ),
                        onCopyProfile: () => _copyLink(
                          url: AboutScreen.githubProfileUrl,
                          label: 'GitHub 链接',
                        ),
                        onOpenRepo: () => _openExternalUrl(
                          url: AboutScreen.repoUrl,
                          label: '项目仓库',
                        ),
                        onCopyRepo: () => _copyLink(
                          url: AboutScreen.repoUrl,
                          label: '仓库链接',
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    const AnimatedEntrance(
                      delay: Duration(milliseconds: 120),
                      child: _AppInfoCard(),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _AboutCard extends StatelessWidget {
  const _AboutCard({required this.padding, required this.child});

  final EdgeInsetsGeometry padding;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
      ),
      child: child,
    );
  }
}

class _ProfileCard extends StatelessWidget {
  const _ProfileCard({
    required this.onOpenProfile,
    required this.onCopyProfile,
  });

  final VoidCallback onOpenProfile;
  final VoidCallback onCopyProfile;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return _AboutCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          BouncyPress(
            pressedScale: 0.94,
            child: GestureDetector(
              onTap: onOpenProfile,
              child: Container(
                width: 82,
                height: 82,
                padding: const EdgeInsets.all(3),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [AppColors.accent, AppColors.accentDeep],
                  ),
                  shape: BoxShape.circle,
                ),
                child: Container(
                  padding: const EdgeInsets.all(2),
                  decoration: const BoxDecoration(
                    color: AppColors.surface,
                    shape: BoxShape.circle,
                  ),
                  child: ClipOval(
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        Container(
                          color: AppColors.backgroundSoft,
                          alignment: Alignment.center,
                          child: const Icon(
                            Icons.person_rounded,
                            size: 32,
                            color: AppColors.accent,
                          ),
                        ),
                        Image.asset(
                          AboutScreen.githubAvatarAsset,
                          key: const Key('img_github_avatar'),
                          fit: BoxFit.cover,
                          gaplessPlayback: true,
                          frameBuilder: (
                            context,
                            child,
                            frame,
                            wasSynchronouslyLoaded,
                          ) {
                            if (wasSynchronouslyLoaded) return child;
                            return AnimatedOpacity(
                              opacity: frame == null ? 0.0 : 1.0,
                              duration: const Duration(milliseconds: 220),
                              curve: Curves.easeOutCubic,
                              child: child,
                            );
                          },
                          errorBuilder: (_, _, _) => const SizedBox.shrink(),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                AboutScreen.githubName,
                style: textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: AppColors.accent.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: AppColors.accent.withValues(alpha: 0.3),
                  ),
                ),
                child: Text(
                  '@${AboutScreen.githubUsername}',
                  style: textTheme.labelMedium?.copyWith(
                    color: AppColors.accent,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: AppColors.backgroundSoft,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
            ),
            child: Text(
              AboutScreen.githubBio,
              textAlign: TextAlign.center,
              style: textTheme.bodyMedium?.copyWith(
                fontFamily: 'monospace',
                fontFamilyFallback: const ['Consolas', 'Courier New'],
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(height: 12),
          const Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.center,
            children: [
              _ProfileMetaChip(
                icon: Icons.location_on_outlined,
                label: AboutScreen.githubLocation,
              ),
              _ProfileMetaChip(
                icon: Icons.folder_copy_outlined,
                label: '${AboutScreen.githubPublicRepos} 个公开仓库',
              ),
            ],
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  key: const Key('btn_open_github_profile'),
                  onPressed: onOpenProfile,
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                  ),
                  icon: const Icon(Icons.open_in_new_rounded, size: 18),
                  label: const FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text('访问 GitHub 主页'),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              OutlinedButton.icon(
                key: const Key('btn_copy_github_profile'),
                onPressed: onCopyProfile,
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.textPrimary,
                  side: BorderSide(color: Colors.white.withValues(alpha: 0.16)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                ),
                icon: const Icon(Icons.copy_rounded, size: 17),
                label: const Text('复制'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _LinksCard extends StatelessWidget {
  const _LinksCard({
    required this.onOpenProfile,
    required this.onCopyProfile,
    required this.onOpenRepo,
    required this.onCopyRepo,
  });

  final VoidCallback onOpenProfile;
  final VoidCallback onCopyProfile;
  final VoidCallback onOpenRepo;
  final VoidCallback onCopyRepo;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return _AboutCard(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'GitHub 相关链接',
            style: textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          _LinkItemTile(
            icon: Icons.person_outline_rounded,
            title: '个人 GitHub 主页',
            subtitle: AboutScreen.githubProfileUrl,
            copyButtonKey: const Key('btn_copy_github_link'),
            onOpen: onOpenProfile,
            onCopy: onCopyProfile,
          ),
          const Divider(height: 10, color: AppColors.divider),
          _LinkItemTile(
            tileKey: const Key('tile_open_repo'),
            copyButtonKey: const Key('btn_copy_repo_link'),
            icon: Icons.source_outlined,
            title: '本项目仓库 · manhua-reader',
            subtitle: AboutScreen.repoUrl,
            onOpen: onOpenRepo,
            onCopy: onCopyRepo,
          ),
        ],
      ),
    );
  }
}

class _AppInfoCard extends StatelessWidget {
  const _AppInfoCard();

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return _AboutCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const AppLogo(size: 42),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      AboutScreen.appName,
                      style: textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '当前版本 ${AboutScreen.appVersion}',
                      style: textTheme.bodySmall?.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.accent.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: AppColors.accent.withValues(alpha: 0.3),
                  ),
                ),
                child: Text(
                  AboutScreen.appVersion,
                  style: textTheme.labelSmall?.copyWith(
                    color: AppColors.accent,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            '基于 Flutter 开发的本地漫画阅读器，支持 PDF、MOBI、CBZ 与图片相册，适配 Windows 桌面端与 Android 手机 / 平板；全本地离线处理，阅读进度与书架数据仅保存在本机。',
            style: textTheme.bodySmall?.copyWith(
              color: AppColors.textSecondary,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 10),
          const Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              _TechBadge(label: 'Flutter'),
              _TechBadge(label: 'PDF · MOBI · CBZ'),
              _TechBadge(label: '图片相册'),
              _TechBadge(label: 'Windows'),
              _TechBadge(label: 'Android'),
            ],
          ),
        ],
      ),
    );
  }
}

class _ProfileMetaChip extends StatelessWidget {
  const _ProfileMetaChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: AppColors.backgroundSoft,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: AppColors.accent),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: textTheme.labelSmall?.copyWith(
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LinkItemTile extends StatelessWidget {
  const _LinkItemTile({
    this.tileKey,
    this.copyButtonKey,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onOpen,
    required this.onCopy,
  });

  final Key? tileKey;
  final Key? copyButtonKey;
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onOpen;
  final VoidCallback onCopy;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return BouncyPress(
      pressedScale: 0.985,
      child: InkWell(
        key: tileKey,
        onTap: onOpen,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: AppColors.accent.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, size: 20, color: AppColors.accent),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.bodySmall?.copyWith(
                        color: AppColors.accent,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                key: copyButtonKey,
                tooltip: '复制$title',
                visualDensity: VisualDensity.compact,
                onPressed: onCopy,
                icon: const Icon(
                  Icons.copy_rounded,
                  size: 18,
                  color: AppColors.textSecondary,
                ),
              ),
              const Icon(
                Icons.open_in_new_rounded,
                size: 17,
                color: AppColors.textSecondary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TechBadge extends StatelessWidget {
  const _TechBadge({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(
        color: AppColors.surfaceHigh,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
      ),
      child: Text(
        label,
        style: textTheme.labelSmall?.copyWith(
          color: AppColors.textPrimary,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
