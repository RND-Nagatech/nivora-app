class LegalSection {
  final String title, body;
  const LegalSection(this.title, this.body);
}

class LegalDocument {
  final String slug, title;
  final List<LegalSection> sections;
  const LegalDocument(this.slug, this.title, this.sections);
}

class LegalContent {
  final List<LegalDocument> documents;
  final String email, phone, address;
  const LegalContent(this.documents, this.email, this.phone, this.address);
}

abstract interface class LegalRepository {
  Future<LegalContent> load();
  Future<bool> openEmail(String email);
}
