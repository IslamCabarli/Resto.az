import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:resto_core/resto_core.dart';

import '../domain/staff_menu.dart';

final staffMenuProvider = Provider(
  (ref) => StaffMenuRepository(ref.watch(apiClientProvider)),
);

class StaffMenuRepository {
  const StaffMenuRepository(this.api);
  final ApiClient api;
  static const items = 'staff/menu/items';

  Future<StaffMenu> load(int venue, CancelToken cancel) async =>
      StaffMenu.parse(
        venue,
        await api.request(
          'staff/menu',
          cancelToken: cancel,
          expectedStatus: 200,
        ),
      );

  Future<void> save(
    int venue,
    int category,
    StaffItem? item,
    Map<String, Object?> fields,
    CancelToken cancel,
  ) async {
    final result = await api.request(
      item == null ? items : '$items/${item.id}',
      method: item == null ? 'POST' : 'PATCH',
      expectedStatus: item == null ? 201 : 200,
      data: item == null ? {...fields, 'category_id': category} : fields,
      ifMatchVersion: item?.version,
      cancelToken: cancel,
    );
    final saved = StaffItem.parse(venue, category, jsonObject(result)['data']);
    if (saved.archived ||
        (item != null &&
            (saved.id != item.id || saved.version <= item.version))) {
      throw const AppError('invalid_response');
    }
  }

  Future<void> archive(StaffItem item, CancelToken cancel) async {
    await api.request(
      '$items/${item.id}',
      method: 'DELETE',
      expectedStatus: 204,
      ifMatchVersion: item.version,
      cancelToken: cancel,
    );
  }
}
