import 'dart:typed_data';

sealed class BusinessEvent {
  const BusinessEvent();
}

class BusinessRequested extends BusinessEvent {
  const BusinessRequested();
}

class BusinessSaved extends BusinessEvent {
  final String name, type, address;
  const BusinessSaved(this.name, this.type, this.address);
}

class ReceiptProfileSaved extends BusinessEvent {
  final String name, phone, address, footer;
  const ReceiptProfileSaved(this.name, this.phone, this.address, this.footer);
}

class BusinessLogoUploaded extends BusinessEvent {
  final Uint8List bytes;
  final String filename;
  const BusinessLogoUploaded(this.bytes, this.filename);
}

class BusinessLogoRemoved extends BusinessEvent {
  const BusinessLogoRemoved();
}
