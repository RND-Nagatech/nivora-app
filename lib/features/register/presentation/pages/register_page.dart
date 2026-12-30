import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../shared/widgets/app_system_ui.dart';
import '../../../../utils/app_assets.dart';
import '../../../legal/presentation/legal_page.dart';
import '../../../login/presentation/widgets/login_backdrop.dart';
import '../../../login/presentation/widgets/login_style.dart';
import '../../domain/value_objects/register_input.dart';
import '../../domain/value_objects/register_validation.dart';
import '../bloc/register_bloc.dart';
import '../bloc/register_event.dart';
import '../bloc/register_state.dart';
import '../widgets/register_field.dart';

class RegisterPage extends StatefulWidget {
  final void Function(bool created) onBackToLogin;
  const RegisterPage({super.key, required this.onBackToLogin});
  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController(),
      _email = TextEditingController(),
      _phone = TextEditingController(),
      _password = TextEditingController(),
      _confirmation = TextEditingController();
  bool _accepted = false,
      _termsError = false,
      _hidePassword = true,
      _hideConfirmation = true;
  @override
  void dispose() {
    for (final controller in [
      _name,
      _email,
      _phone,
      _password,
      _confirmation,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  void _edited() => context.read<RegisterBloc>().add(const RegisterEdited());
  void _submit() {
    final bloc = context.read<RegisterBloc>();
    if (bloc.state.busy) return;
    FocusScope.of(context).unfocus();
    final valid = _form.currentState?.validate() ?? false;
    setState(() => _termsError = !_accepted);
    if (!valid || !_accepted) return;
    bloc.add(
      RegisterSubmitted(
        RegisterInput(
          name: _name.text,
          email: _email.text,
          phone: _phone.text,
          password: _password.text,
          confirmation: _confirmation.text,
          acceptedTerms: _accepted,
        ),
      ),
    );
  }

  void _legal(String slug) {
    FocusScope.of(context).unfocus();
    Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => LegalPage(slug: slug)));
  }

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
    value: AppSystemUi.lightCanvas,
    child: Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          const Positioned.fill(child: LoginBackdrop()),
          SafeArea(
            child: BlocConsumer<RegisterBloc, RegisterState>(
              listener: (context, state) {
                if (state.status == RegisterStatus.success) {
                  TextInput.finishAutofillContext(shouldSave: false);
                  _password.clear();
                  _confirmation.clear();
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (mounted) widget.onBackToLogin(true);
                  });
                }
              },
              builder: (context, state) => PopScope(
                canPop: !state.busy,
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 480),
                    child: SingleChildScrollView(
                      keyboardDismissBehavior:
                          ScrollViewKeyboardDismissBehavior.onDrag,
                      padding: const EdgeInsets.fromLTRB(24, 12, 24, 20),
                      child: AutofillGroup(
                        onDisposeAction: AutofillContextAction.cancel,
                        child: Form(
                          key: _form,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Align(
                                alignment: Alignment.centerLeft,
                                child: IconButton(
                                  tooltip: 'Kembali ke login',
                                  onPressed: state.busy
                                      ? null
                                      : () => widget.onBackToLogin(false),
                                  style: IconButton.styleFrom(
                                    backgroundColor: Colors.white,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                    elevation: 2,
                                  ),
                                  icon: const Icon(
                                    Icons.chevron_left_rounded,
                                    size: 28,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 12),
                              const Text(
                                'Buat akun baru',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 28,
                                  fontWeight: FontWeight.w800,
                                  color: LoginStyle.ink,
                                  letterSpacing: -.6,
                                ),
                              ),
                              const SizedBox(height: 6),
                              const Text(
                                'Mulai kelola bisnis konsinyasi kamu',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 17,
                                  color: LoginStyle.muted,
                                ),
                              ),
                              const SizedBox(height: 24),
                              RegisterField(
                                controller: _name,
                                label: 'Nama lengkap',
                                hint: 'Contoh: Budi Santoso',
                                icon: Icons.person_outline_rounded,
                                validator: RegisterValidation.name,
                                enabled: !state.busy,
                                onEdited: _edited,
                                autofill: const [AutofillHints.name],
                              ),
                              const SizedBox(height: 12),
                              RegisterField(
                                controller: _email,
                                label: 'Email',
                                hint: 'nama@email.com',
                                icon: Icons.mail_outline_rounded,
                                validator: RegisterValidation.email,
                                enabled: !state.busy,
                                onEdited: _edited,
                                keyboard: TextInputType.emailAddress,
                                autofill: const [AutofillHints.email],
                              ),
                              const SizedBox(height: 12),
                              RegisterField(
                                controller: _phone,
                                label: 'Nomor HP',
                                hint: 'Contoh: 081234567890',
                                icon: Icons.phone_outlined,
                                validator: RegisterValidation.phone,
                                enabled: !state.busy,
                                onEdited: _edited,
                                keyboard: TextInputType.phone,
                                autofill: const [AutofillHints.telephoneNumber],
                              ),
                              const SizedBox(height: 12),
                              RegisterField(
                                controller: _password,
                                label: 'Password',
                                hint: 'Minimal 12 karakter',
                                icon: Icons.lock_outline_rounded,
                                validator: RegisterValidation.password,
                                enabled: !state.busy,
                                onEdited: _edited,
                                obscure: _hidePassword,
                                keyboard: TextInputType.visiblePassword,
                                autofill: const [AutofillHints.newPassword],
                                toggle: () => setState(
                                  () => _hidePassword = !_hidePassword,
                                ),
                              ),
                              const SizedBox(height: 12),
                              RegisterField(
                                controller: _confirmation,
                                label: 'Konfirmasi password',
                                hint: 'Ulangi password',
                                icon: Icons.lock_outline_rounded,
                                validator: (value) =>
                                    RegisterValidation.confirmation(
                                      value,
                                      _password.text,
                                    ),
                                enabled: !state.busy,
                                onEdited: _edited,
                                obscure: _hideConfirmation,
                                keyboard: TextInputType.visiblePassword,
                                autofill: const [AutofillHints.newPassword],
                                action: TextInputAction.done,
                                onDone: _submit,
                                toggle: () => setState(
                                  () => _hideConfirmation = !_hideConfirmation,
                                ),
                              ),
                              const SizedBox(height: 10),
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: [
                                  Checkbox(
                                    value: _accepted,
                                    activeColor: LoginStyle.green,
                                    onChanged: state.busy
                                        ? null
                                        : (value) {
                                            setState(() {
                                              _accepted = value ?? false;
                                              _termsError = false;
                                            });
                                            _edited();
                                          },
                                  ),
                                  Expanded(
                                    child: Wrap(
                                      crossAxisAlignment:
                                          WrapCrossAlignment.center,
                                      children: [
                                        const Text('Saya setuju dengan '),
                                        _LegalLink(
                                          'Syarat & Ketentuan',
                                          () => _legal('syarat-dan-ketentuan'),
                                        ),
                                        const Text(' serta '),
                                        _LegalLink(
                                          'Kebijakan Privasi',
                                          () => _legal('kebijakan-privasi'),
                                        ),
                                        const Text(' NIVORA'),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              if (_termsError)
                                const Text(
                                  'Setujui ketentuan untuk melanjutkan.',
                                  style: TextStyle(color: Colors.red),
                                ),
                              if (state.error != null)
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 8,
                                  ),
                                  child: Semantics(
                                    liveRegion: true,
                                    child: Text(
                                      state.error!,
                                      style: TextStyle(
                                        color: Theme.of(
                                          context,
                                        ).colorScheme.error,
                                      ),
                                    ),
                                  ),
                                ),
                              const SizedBox(height: 12),
                              _RegisterButton(
                                busy: state.busy,
                                onPressed: _submit,
                              ),
                              const SizedBox(height: 12),
                              Wrap(
                                alignment: WrapAlignment.center,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  const Text('Sudah punya akun? '),
                                  _LegalLink(
                                    'Masuk',
                                    state.busy
                                        ? null
                                        : () => widget.onBackToLogin(false),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              Image.asset(
                                AppAssets.splashWelcome,
                                fit: BoxFit.contain,
                                height: 150,
                                filterQuality: FilterQuality.high,
                                excludeFromSemantics: true,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class _LegalLink extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;
  const _LegalLink(this.label, this.onTap);
  @override
  Widget build(BuildContext context) => Semantics(
    link: true,
    child: InkWell(
      onTap: onTap,
      child: Text(
        label,
        style: const TextStyle(
          color: LoginStyle.green,
          fontWeight: FontWeight.w700,
          fontSize: 15,
        ),
      ),
    ),
  );
}

class _RegisterButton extends StatelessWidget {
  final bool busy;
  final VoidCallback onPressed;
  const _RegisterButton({required this.busy, required this.onPressed});
  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      gradient: LoginStyle.actionGradient,
      borderRadius: BorderRadius.circular(16),
      boxShadow: const [
        BoxShadow(
          color: Color(0x1712A82B),
          blurRadius: 14,
          offset: Offset(0, 5),
        ),
      ],
    ),
    child: FilledButton(
      onPressed: busy ? null : onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: Colors.transparent,
        disabledBackgroundColor: Colors.transparent,
        foregroundColor: Colors.white,
        shadowColor: Colors.transparent,
        minimumSize: const Size.fromHeight(52),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        textStyle: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
      ),
      child: busy
          ? const SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: Colors.white,
              ),
            )
          : const Text('Daftar'),
    ),
  );
}
