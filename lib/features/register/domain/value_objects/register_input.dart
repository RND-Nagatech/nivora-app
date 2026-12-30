class RegisterInput {
  final String name, email, phone, password, confirmation;
  final bool acceptedTerms;
  const RegisterInput({
    required this.name,
    required this.email,
    required this.phone,
    required this.password,
    required this.confirmation,
    required this.acceptedTerms,
  });
}
