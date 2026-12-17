import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/providers/core_providers.dart';
import '../../data/datasources/library_local_datasource.dart';
import '../../data/repositories/library_repository_impl.dart';
import '../../domain/entities/library_entities.dart';
import '../../domain/repositories/library_repository.dart';

final libraryLocalDataSourceProvider = Provider<LibraryLocalDataSource>((ref) {
  return LibraryLocalDataSource(
    ref.watch(appDatabaseProvider),
    ref.watch(pdfFileServiceProvider),
  );
});

final libraryRepositoryProvider = Provider<LibraryRepository>((ref) {
  return LibraryRepositoryImpl(ref.watch(libraryLocalDataSourceProvider));
});

final bookmarksProvider =
    FutureProvider.family<List<BookmarkItem>, String>((ref, itemType) async {
  return ref.watch(libraryRepositoryProvider).getBookmarks(itemType: itemType);
});

typedef LibraryLookupArgs = ({String itemType, int itemId});

final isBookmarkedProvider =
    FutureProvider.family<bool, LibraryLookupArgs>((ref, args) async {
  return ref.watch(libraryRepositoryProvider).isBookmarked(
        itemType: args.itemType,
        itemId: args.itemId,
      );
});

final downloadsProvider = FutureProvider<List<DownloadItem>>((ref) async {
  return ref.watch(libraryRepositoryProvider).getDownloads();
});

final isDownloadedProvider =
    FutureProvider.family<bool, LibraryLookupArgs>((ref, args) async {
  return ref.watch(libraryRepositoryProvider).isDownloaded(
        itemType: args.itemType,
        itemId: args.itemId,
      );
});

