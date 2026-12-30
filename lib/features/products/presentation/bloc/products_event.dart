import 'dart:typed_data';
import '../../domain/entities/product.dart';

sealed class ProductsEvent {
  const ProductsEvent();
}

class ProductsRequested extends ProductsEvent {
  final String search;
  final int page;
  const ProductsRequested({this.search = '', this.page = 1});
}

class WorkspaceSubmitted extends ProductsEvent {
  final String businessName;
  const WorkspaceSubmitted(this.businessName);
}

class ProductSubmitted extends ProductsEvent {
  final ProductInput input;
  final String? id;
  final Uint8List? photo;
  final String? photoName;
  const ProductSubmitted(this.input, {this.id, this.photo, this.photoName});
}

class ProductArchived extends ProductsEvent {
  final String id;
  const ProductArchived(this.id);
}
