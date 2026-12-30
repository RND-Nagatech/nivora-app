import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../shared/widgets/app_system_ui.dart';
import '../../../../utils/app_assets.dart';
import '../../domain/repositories/login_repository.dart';
import '../bloc/login_bloc.dart';
import '../bloc/login_event.dart';
import '../bloc/login_state.dart';
import '../widgets/login_backdrop.dart';
import '../widgets/login_form.dart';
import '../widgets/login_header.dart';
import '../widgets/login_style.dart';

class LoginPage extends StatefulWidget {
  final VoidCallback onRegister;
  final Future<bool?> Function() onForgotPassword;
  final LoginRepository repository;
  const LoginPage({
    super.key,
    required this.onRegister,
    required this.onForgotPassword,
    required this.repository,
  });

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _form = GlobalKey<FormState>();
  final _identifier = TextEditingController();
  final _password = TextEditingController();
  final _passwordFocus = FocusNode();
  bool _edited = false;

  @override
  void initState() {
    super.initState();
    _restoreRememberedLogin();
    context.read<LoginBloc>().add(const LoginStarted());
  }

  Future<void> _restoreRememberedLogin() async {
    try {
      final remembered = await widget.repository.readRememberedLogin();
      if (!mounted || _edited || remembered == null) return;
      if (_identifier.text.isEmpty) _identifier.text = remembered.identifier;
      if (_identifier.text == remembered.identifier &&
          _password.text.isEmpty &&
          remembered.password != null) {
        _password.text = remembered.password!;
      }
    } catch (_) {
      // Secure-storage prefill is optional; the form remains usable.
    }
  }

  Future<void> _openForgotPassword() async {
    final passwordChanged = await widget.onForgotPassword();
    if (mounted && passwordChanged == true) _password.clear();
  }

  @override
  void dispose() {
    _identifier.dispose();
    _password.dispose();
    _passwordFocus.dispose();
    super.dispose();
  }

  void _inputEdited(String _) {
    _edited = true;
    context.read<LoginBloc>().add(const LoginInputEdited());
  }

  void _submit() {
    final bloc = context.read<LoginBloc>();
    if (bloc.state.busy) return;
    FocusScope.of(context).unfocus();
    if (!(_form.currentState?.validate() ?? false)) return;
    _edited = true;
    bloc.add(
      LoginSubmitted(identifier: _identifier.text, password: _password.text),
    );
  }

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
    value: AppSystemUi.lightCanvas,
    child: Scaffold(
      backgroundColor: LoginStyle.background,
      body: Stack(
        children: [
          const Positioned.fill(child: LoginBackdrop()),
          SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: LayoutBuilder(
                  builder: (context, viewport) {
                    final scale = (viewport.maxWidth / 390).clamp(0.85, 1.1);
                    final compact = viewport.maxHeight < 760 * scale;
                    final padding = viewport.maxWidth < 360 ? 20.0 : 24.0;
                    return BlocConsumer<LoginBloc, LoginState>(
                      listenWhen: (previous, current) =>
                          previous.rememberedIdentifier !=
                              current.rememberedIdentifier ||
                          (previous.status != LoginStatus.ready &&
                              current.status == LoginStatus.ready),
                      listener: (context, state) {
                        if (!_edited &&
                            _identifier.text.isEmpty &&
                            state.rememberedIdentifier != null) {
                          _identifier.text = state.rememberedIdentifier!;
                        }
                        if (state.status == LoginStatus.ready &&
                            state.entry != null) {
                          TextInput.finishAutofillContext(shouldSave: false);
                          _password.clear();
                        }
                      },
                      builder: (context, state) => SingleChildScrollView(
                        keyboardDismissBehavior:
                            ScrollViewKeyboardDismissBehavior.onDrag,
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            minHeight: viewport.maxHeight,
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Padding(
                                padding: EdgeInsets.fromLTRB(
                                  padding,
                                  compact ? 8 : 20,
                                  padding,
                                  0,
                                ),
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    LoginHeader(compact: compact, scale: scale),
                                    SizedBox(
                                      height: (compact ? 24 : 32) * scale,
                                    ),
                                    LoginForm(
                                      formKey: _form,
                                      identifier: _identifier,
                                      password: _password,
                                      passwordFocus: _passwordFocus,
                                      state: state,
                                      onSubmit: _submit,
                                      onInputEdited: _inputEdited,
                                      onRegister: widget.onRegister,
                                      onForgotPassword: _openForgotPassword,
                                    ),
                                  ],
                                ),
                              ),
                              Padding(
                                padding: EdgeInsets.fromLTRB(
                                  padding,
                                  12,
                                  padding,
                                  8,
                                ),
                                child: Image.asset(
                                  AppAssets.splashWelcome,
                                  width: viewport.maxWidth - padding * 2,
                                  height:
                                      (viewport.maxWidth - padding * 2) *
                                      1024 /
                                      1536,
                                  fit: BoxFit.contain,
                                  filterQuality: FilterQuality.high,
                                  semanticLabel: 'Toko dengan barang titipan',
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
