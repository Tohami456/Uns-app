import 'originals.dart';

OriginalStore platformOriginalStore() => _WebStore();

class _WebStore implements OriginalStore {
  @override
  bool get canSave => false;
  @override
  Future<String?> path(OriginalPdf pdf) async => null;
  @override
  Future<void> delete(OriginalPdf pdf) async {}
  @override
  Future<String> download(OriginalPdf pdf, void Function(double) onProgress) =>
      throw UnsupportedError('web');
}
