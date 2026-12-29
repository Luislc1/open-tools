import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../l10n/app_localizations.dart';
import '../../shared/theme/tokens.dart';
import '../../shared/widgets/labeled_field.dart';
import '../../shared/widgets/notice.dart';
import '../../shared/widgets/primary_button.dart';
import '../../shared/widgets/tool_header.dart';
import '../navigation/app_router.dart';
import 'delete_profile_sheet.dart';
import 'profile.dart';
import 'profile_view_model.dart';

/// O máximo de um endereço de e-mail; serve de folga para os outros campos.
const _maxFieldLength = 254;

/// Abaixo desta altura útil, como com o teclado aberto em um aparelho pequeno,
/// "Salvar" rola junto com o conteúdo.
const _minHeightForFixedAction = 320.0;

/// "Meu contato". Voltar sem salvar descarta o que foi digitado.
class ProfileEditScreen extends StatelessWidget {
  const ProfileEditScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = context.read<ProfileViewModel>();
    // Só abre com o Perfil lido, para não gravar um vazio por cima.
    final state = store.state;
    if (state is! ProfileLoaded) {
      return Scaffold(
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ToolHeader.neutral(title: AppLocalizations.of(context).profileMine),
            Notice.error(AppLocalizations.of(context).profileUnavailable),
          ],
        ),
      );
    }
    return ChangeNotifierProvider(
      create: (_) => ProfileFormViewModel(store),
      child: _Form(state.profile),
    );
  }
}

class _Form extends StatefulWidget {
  const _Form(this.initial);

  final Profile initial;

  @override
  State<_Form> createState() => _FormState();
}

class _FormState extends State<_Form> {
  late final _name = TextEditingController(text: widget.initial.name);
  late final _phone = TextEditingController(text: widget.initial.phone);
  late final _email = TextEditingController(text: widget.initial.email);
  final _phoneKey = GlobalKey();
  final _emailKey = GlobalKey();
  final _failureKey = GlobalKey();

  /// O painel de apagar está aberto ou saindo.
  bool _asking = false;

  /// A tela abriu com dados. Não muda enquanto ela fecha.
  late final bool _hadData = !widget.initial.isEmpty;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _email.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    FocusManager.instance.primaryFocus?.unfocus();
    final form = context.read<ProfileFormViewModel>();
    final saved = await form.save(
      name: _name.text,
      phone: _phone.text,
      email: _email.text,
    );
    if (!mounted) return;
    if (saved) return _close();
    if (form.failure != null) return _reveal(_failureKey);
    if (form.invalid.isEmpty) return;
    _reveal(form.invalid.contains(ProfileField.phone) ? _phoneKey : _emailKey);
  }

  /// Rola até o erro, se ele estiver fora da vista.
  void _reveal(GlobalKey key) {
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      // O fim primeiro: se o erro não couber inteiro, vale o começo dele.
      for (final policy in [
        ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
        ScrollPositionAlignmentPolicy.keepVisibleAtStart,
      ]) {
        final target = key.currentContext;
        if (target == null || !target.mounted) return;
        await Scrollable.ensureVisible(target, alignmentPolicy: policy);
      }
    });
  }

  Future<void> _delete() async {
    FocusManager.instance.primaryFocus?.unfocus();
    final form = context.read<ProfileFormViewModel>();
    setState(() => _asking = true);
    final confirmed = await confirmProfileDeletion(context);
    if (!mounted) return;
    setState(() => _asking = false);
    if (!confirmed) return;
    final deleted = await form.delete();
    if (!mounted) return;
    if (deleted) return _close();
    _reveal(_failureKey);
  }

  /// Se a pessoa já saiu enquanto gravava, não fecha outra tela.
  void _close() {
    if (!mounted || !(ModalRoute.of(context)?.isCurrent ?? false)) return;
    context.canPop() ? context.pop() : context.go(AppPaths.profile);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final form = context.watch<ProfileFormViewModel>();
    final formatters = [LengthLimitingTextInputFormatter(_maxFieldLength)];
    final action = Padding(
      padding: EdgeInsets.fromLTRB(
        AppSizes.screenMargin,
        10,
        AppSizes.screenMargin,
        MediaQuery.paddingOf(context).bottom + 8,
      ),
      child: PrimaryButton(
        label: l10n.profileSave,
        onPressed: form.busy ? null : _save,
      ),
    );

    return AbsorbPointer(
      absorbing: _asking,
      child: Scaffold(
        body: Column(
          children: [
            ToolHeader.neutral(title: l10n.profileMine),
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final fixed =
                      constraints.maxHeight >= _minHeightForFixedAction;
                  return Column(
                    children: [
                      Expanded(
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.only(top: 12, bottom: 8),
                          keyboardDismissBehavior:
                              ScrollViewKeyboardDismissBehavior.onDrag,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              LabeledField(
                                label: l10n.profileName,
                                hint: l10n.profileOptional,
                                controller: _name,
                                keyboardType: TextInputType.name,
                                textCapitalization: TextCapitalization.words,
                                textInputAction: TextInputAction.next,
                                autocorrect: false,
                                inputFormatters: formatters,
                              ),
                              LabeledField(
                                key: _phoneKey,
                                label: l10n.profilePhone,
                                hint: l10n.profileOptional,
                                controller: _phone,
                                keyboardType: TextInputType.phone,
                                textInputAction: TextInputAction.next,
                                autocorrect: false,
                                inputFormatters: formatters,
                                errorText:
                                    form.invalid.contains(ProfileField.phone)
                                    ? l10n.profilePhoneError(
                                        minPhoneDigits,
                                        maxPhoneDigits,
                                      )
                                    : null,
                                onChanged: (_) =>
                                    form.edited(ProfileField.phone),
                              ),
                              LabeledField(
                                key: _emailKey,
                                label: l10n.profileEmail,
                                hint: l10n.profileOptional,
                                controller: _email,
                                keyboardType: TextInputType.emailAddress,
                                textInputAction: TextInputAction.done,
                                autocorrect: false,
                                inputFormatters: formatters,
                                errorText:
                                    form.invalid.contains(ProfileField.email)
                                    ? l10n.profileEmailError
                                    : null,
                                onChanged: (_) =>
                                    form.edited(ProfileField.email),
                              ),
                              Notice.neutral(l10n.profileUse),
                              if (form.failure case final failure?)
                                Notice.error(
                                  key: _failureKey,
                                  switch (failure) {
                                    ProfileFormFailure.save =>
                                      l10n.profileNotSaved,
                                    ProfileFormFailure.delete =>
                                      l10n.profileNotDeleted,
                                  },
                                ),
                              if (_hadData)
                                Padding(
                                  padding: const EdgeInsets.fromLTRB(
                                    AppSizes.screenMargin,
                                    12,
                                    AppSizes.screenMargin,
                                    0,
                                  ),
                                  child: Align(
                                    alignment: Alignment.centerLeft,
                                    child: TextButton(
                                      onPressed: form.busy ? null : _delete,
                                      child: Text(l10n.profileDelete),
                                    ),
                                  ),
                                ),
                              if (!fixed) action,
                            ],
                          ),
                        ),
                      ),
                      if (fixed) action,
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
