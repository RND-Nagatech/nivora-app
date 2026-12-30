class AppFailure implements Exception {
  final String message;
  final String code;
  final String? requestId;
  const AppFailure(this.message, {required this.code, this.requestId});
  @override
  String toString() => message;
}
