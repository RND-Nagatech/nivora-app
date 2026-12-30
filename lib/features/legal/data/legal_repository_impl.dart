import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import '../domain/legal_document.dart';

class LegalRepositoryImpl implements LegalRepository {
  const LegalRepositoryImpl();
  @override
  Future<LegalContent> load() async {
    final json =
        jsonDecode(await rootBundle.loadString('assets/legal/documents.json'))
            as Map<String, dynamic>;
    final contact = json['contact'] as Map<String, dynamic>;
    final docs = (json['documents'] as List)
        .cast<Map<String, dynamic>>()
        .map(
          (doc) => LegalDocument(
            doc['slug'] as String,
            doc['title'] as String,
            (doc['sections'] as List)
                .cast<Map<String, dynamic>>()
                .map(
                  (section) => LegalSection(
                    section['title'] as String,
                    section['body'] as String,
                  ),
                )
                .toList(),
          ),
        )
        .toList();
    return LegalContent(
      docs,
      contact['email'] as String,
      contact['phone'] as String,
      contact['address'] as String,
    );
  }

  @override
  Future<bool> openEmail(String email) => launchUrl(
    Uri(scheme: 'mailto', path: email, query: 'subject=NIVORA%20Support'),
    mode: LaunchMode.externalApplication,
  );
}
