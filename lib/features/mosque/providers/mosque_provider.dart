import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/supabase_provider.dart';
import '../../../models/mosque_model.dart';
import '../data/mosque_repository.dart';

final mosqueRepositoryProvider = Provider<MosqueRepository>((ref) {
  return MosqueRepository(ref.watch(supabaseClientProvider));
});

/// Fetches all mosques ordered alphabetically.
final mosquesProvider = FutureProvider<List<MosqueModel>>((ref) async {
  return ref.watch(mosqueRepositoryProvider).fetchMosques();
});

/// Fetches a single mosque by ID (e.g., the signed-in user's home mosque).
final mosqueByIdProvider =
    FutureProvider.family<MosqueModel?, String>((ref, mosqueId) async {
  return ref.watch(mosqueRepositoryProvider).fetchMosqueById(mosqueId);
});
