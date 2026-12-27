import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/providers/manga_provider.dart';
import '../../data/providers/mangadex/mangadex_provider.dart';
import '../database/app_database.dart';
import '../network/mangadex_http_client.dart';

final appDatabaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
});

final mangaDexHttpClientProvider = Provider<MangaDexHttpClient>((ref) {
  final client = MangaDexHttpClient();
  ref.onDispose(client.dispose);
  return client;
});

final mangaProvider = Provider<MangaProvider>((ref) {
  final client = ref.watch(mangaDexHttpClientProvider);
  return MangaDexProvider(client);
});
