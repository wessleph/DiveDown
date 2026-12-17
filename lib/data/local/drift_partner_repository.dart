import '../../domain/partner/partner.dart';
import 'database.dart';

/// Dive partners in the local database (ADR 0011).
class DriftPartnerRepository implements PartnerRepository {
  // ignore: avoid_unused_constructor_parameters
  DriftPartnerRepository(AppDatabase db);

  @override
  Future<List<Partner>> list(String diverId) =>
      throw UnimplementedError('T78.2');

  @override
  Future<List<Partner>> recent(String diverId) =>
      throw UnimplementedError('T78.9');

  @override
  Future<void> update(Partner partner) => throw UnimplementedError('T78.2');

  @override
  Future<void> delete(String id) => throw UnimplementedError('T78.2');

  @override
  Future<List<({Partner partner, int dives})>> ranking(
    String diverId, {
    int limit = 5,
  }) => throw UnimplementedError('T78.13');
}
