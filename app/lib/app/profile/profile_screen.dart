import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/module/tool_module.dart';
import '../../l10n/app_localizations.dart';
import '../../shared/theme/tokens.dart';
import '../../shared/widgets/choice_group.dart';
import '../../shared/widgets/list_row.dart';
import '../../shared/widgets/notice.dart';
import '../../shared/widgets/plate.dart';
import '../../shared/widgets/pressable.dart';
import '../../shared/widgets/scaled_text.dart';
import '../../shared/widgets/secondary_button.dart';
import '../../shared/widgets/section_title.dart';
import '../../shared/widgets/tab_title.dart';
import '../navigation/app_router.dart';
import '../settings/app_version.dart';
import '../settings/theme_controller.dart';
import '../settings/theme_preference.dart';
import '../tool_catalog.dart';
import 'profile.dart';
import 'profile_view_model.dart';

/// A aba Perfil: o contato, o tema, o histórico e o Sobre.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key, this.historySection});

  /// A seção "Histórico". Sem valor, a do primeiro módulo que tiver uma; sem
  /// nenhuma, nada aparece.
  final WidgetBuilder? historySection;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late final Future<String?> _version = appVersion();
  bool _themeNotSaved = false;

  @override
  void initState() {
    super.initState();
    final profile = context.read<ProfileViewModel>();
    // Depois do primeiro quadro: a leitura avisa quem escuta.
    WidgetsBinding.instance.addPostFrameCallback((_) => profile.load());
  }

  Future<void> _selectTheme(int index) async {
    final saved = await context.read<ThemeController>().select(
      ThemeChoice.values[index],
    );
    if (mounted) setState(() => _themeNotSaved = !saved);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final state = context.watch<ProfileViewModel>().state;
    final theme = context.watch<ThemeController>().choice;
    final history =
        widget.historySection ??
        context
            .read<ToolCatalog>()
            .modules
            .map((module) => module.historySectionBuilder)
            .nonNulls
            .firstOrNull;
    final filled = state is ProfileLoaded && !state.profile.isEmpty;

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: EdgeInsets.fromLTRB(
            0,
            AppSizes.topContent,
            0,
            MediaQuery.paddingOf(context).bottom,
          ),
          children: [
            TabTitle(
              l10n.tabProfile,
              action: filled
                  ? TextButton(
                      onPressed: () => context.push(AppPaths.editContact),
                      child: Text(l10n.profileEdit),
                    )
                  : null,
            ),
            const SizedBox(height: 12),
            switch (state) {
              // A leitura é rápida: nada pisca no lugar da placa.
              ProfileLoading() => const SizedBox.shrink(),
              ProfileUnavailable() => const _Unavailable(),
              ProfileLoaded(:final profile) => Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSizes.screenMargin,
                ),
                child: profile.isEmpty
                    ? const _EmptyCard()
                    : _ContactCard(profile),
              ),
            },
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSizes.screenMargin,
                10,
                AppSizes.screenMargin,
                0,
              ),
              child: Text(
                l10n.profilePrivacyNote,
                style: AppText.support.copyWith(
                  color: context.colors.secondary,
                ),
              ),
            ),
            SectionTitle(l10n.profileTheme),
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSizes.screenMargin,
              ),
              child: ChoiceGroup(
                labels: [l10n.themeSystem, l10n.themeLight, l10n.themeDark],
                // Na ordem de [ThemeChoice].
                leadings: [
                  _ThemeSwatch.split(
                    AppColors.light.background,
                    AppColors.dark.background,
                  ),
                  _ThemeSwatch(AppColors.light.background),
                  _ThemeSwatch(AppColors.dark.background),
                ],
                selected: theme.index,
                onSelected: _selectTheme,
              ),
            ),
            if (_themeNotSaved) Notice.error(l10n.themeNotSaved),
            if (history != null) Builder(builder: history),
            SectionTitle(l10n.profileAbout),
            FutureBuilder<String?>(
              future: _version,
              builder: (context, snapshot) =>
                  ListRow(label: l10n.aboutVersion, value: snapshot.data),
            ),
            ListRow(label: l10n.aboutLicense, value: 'Apache 2.0'),
            ListRow(
              label: l10n.aboutThirdParty,
              opens: true,
              onTap: () async {
                final version = await _version;
                if (!context.mounted) return;
                showLicensePage(
                  context: context,
                  // Por cima das abas, sem a barra.
                  useRootNavigator: true,
                  applicationName: l10n.appTitle,
                  applicationVersion: version,
                );
              },
            ),
            ListRow(
              label: l10n.aboutPrivacy,
              opens: true,
              onTap: () => context.push(AppPaths.privacy),
            ),
          ],
        ),
      ),
    );
  }
}

class _Unavailable extends StatelessWidget {
  const _Unavailable();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Notice.error(l10n.profileUnavailable, tight: true),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSizes.screenMargin,
            12,
            AppSizes.screenMargin,
            0,
          ),
          child: SecondaryButton(
            label: l10n.profileRetry,
            onPressed: () => context.read<ProfileViewModel>().load(),
          ),
        ),
      ],
    );
  }
}

class _EmptyCard extends StatelessWidget {
  const _EmptyCard();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Plate(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _PlateTitle(l10n.profileCardTitle),
          const SizedBox(height: 6),
          Text(l10n.profileCardMessage),
          const SizedBox(height: 18),
          _PlateButton(
            label: l10n.profileFill,
            onPressed: () => context.push(AppPaths.editContact),
          ),
        ],
      ),
    );
  }
}

class _ContactCard extends StatelessWidget {
  const _ContactCard(this.profile);

  final Profile profile;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    // Sem nome, o telefone ou o e-mail vira o título.
    final [title, ...others] = [
      profile.name,
      profile.phone,
      profile.email,
    ].where((value) => value.isNotEmpty).toList();
    final module = context
        .read<ToolCatalog>()
        .modules
        .where((module) => module.contactPath != null)
        .firstOrNull;
    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: l10n.profileCardLabel,
      child: Plate(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _PlateTitle(title),
            for (final line in others) ...[
              const SizedBox(height: 6),
              Text(line),
            ],
            if (module != null) ...[
              const SizedBox(height: 18),
              _PlateButton(
                label: l10n.profileCreateQrCode,
                // Os dados vão em memória, nunca no caminho.
                onPressed: () => context.push(
                  module.contactPath!,
                  extra: ContactData(
                    name: profile.name,
                    phone: profile.phone,
                    email: profile.email,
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

class _PlateTitle extends StatelessWidget {
  const _PlateTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return ScaledText(
      text,
      style: AppText.plate.copyWith(color: context.colors.onPlate),
      maxScale: AppTextScale.large,
    );
  }
}

/// O botão branco de dentro da placa.
class _PlateButton extends StatelessWidget {
  const _PlateButton({required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return MergeSemantics(
      child: Semantics(
        button: true,
        child: Pressable(
          color: colors.shortcut,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadii.control),
          ),
          onTap: onPressed,
          child: Container(
            constraints: const BoxConstraints(minHeight: AppSizes.minTouch),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            alignment: Alignment.center,
            child: Text(
              label,
              textAlign: TextAlign.center,
              style: AppText.button.copyWith(color: colors.onShortcut),
            ),
          ),
        ),
      ),
    );
  }
}

/// A amostra redonda de um tema: uma cor, ou metade de cada.
class _ThemeSwatch extends StatelessWidget {
  const _ThemeSwatch(this.left) : right = null;
  const _ThemeSwatch.split(this.left, this.right);

  final Color left;
  final Color? right;

  static const _size = 20.0;

  @override
  Widget build(BuildContext context) {
    final right = this.right;
    return Container(
      width: _size,
      height: _size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: right == null ? left : null,
        gradient: right == null
            ? null
            : LinearGradient(
                colors: [left, left, right, right],
                stops: const [0, 0.5, 0.5, 1],
              ),
        border: Border.all(
          color: context.colors.control,
          width: AppSizes.outlineBorder,
        ),
      ),
    );
  }
}
