import '../../domain/entities/login_entry.dart';
import '../../domain/value_objects/login_input.dart';

class RememberedLoginModel {
  final String identifier;
  final String? password;
  const RememberedLoginModel(this.identifier, {this.password});

  static RememberedLoginModel? fromJson(Object? value) {
    if (value is! Map || value['identifier'] is! String) return null;
    final identifier = value['identifier'] as String;
    if (LoginInput.identifierError(identifier) != null) return null;
    final rawPassword = value['password'];
    final password =
        rawPassword is String && LoginInput.passwordError(rawPassword) == null
        ? rawPassword
        : null;
    return RememberedLoginModel(identifier, password: password);
  }

  Map<String, String> toJson() {
    final result = <String, String>{'identifier': identifier};
    final saved = password;
    if (saved != null) result['password'] = saved;
    return result;
  }

  RememberedLogin toEntity() => RememberedLogin(identifier, password: password);
}
