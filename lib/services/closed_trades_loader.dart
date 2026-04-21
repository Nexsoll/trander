import 'dart:math';
import 'package:hive/hive.dart';
import 'package:ctrader_example_app/models/trader_data.dart';
import 'package:ctrader_example_app/remote/proto.dart';
import 'package:ctrader_example_app/remote/remote_api.dart';
import 'package:ctrader_example_app/states/user_state.dart';
import 'package:get_it/get_it.dart';

@HiveType(typeId: 1)
class ClosedTradesLoader {
  static const String HIVE_BOX_NAME = 'closed_trades';
  late Box<Map> _box;

  // الصفقات المتاحة حاليًا
  List<ProtoOADeal> newDeals = [];
  // نسخة احتياطية من الصفقات للفلترة
  List<ProtoOADeal> _filterDateTimeDeals = [];
  // تفاصيل مقاصة الصفقات
  Map<int, List<ProtoOADealOffset>> dealOffsets = {};

  // توقيت آخر صفقة تم تحميلها
  int timestampOfLastDeal = DateTime.now().millisecondsSinceEpoch;
  // تاريخ البداية للتحميل (يُحدد عند البدء)
  late int startTimestamp;

  // ثوابت التكوين
  int DEALS_PER_PAGE = 100;
  static const int MAX_REQUESTS_PER_BATCH = 3;
  static const int MAX_DEALS_PER_BATCH = 200;
  static const Duration REQUEST_THROTTLE = Duration(milliseconds: 500);

  // حالة التحميل
  bool isLoading = false;
  bool hasMoreData = true;
  bool reachedRegistrationDate = false;

  // معلومات التحميل
  int _totalLoadedDeals = 0;
  int _lastBatchSize = 0;
  DateTime? _lastLoadTime;
  Set<int> _loadedDealIds = {};

  // وظيفة مرجعية للإشعار عند اكتمال التحميل
  Function(int loadedCount, bool hasMore)? onBatchLoaded;

  TraderData get trader => GetIt.I<UserState>().selectedTrader;

  ClosedTradesLoader() {
    _initHive();
    try {
      final now = DateTime.now().millisecondsSinceEpoch;
      timestampOfLastDeal = now;
      startTimestamp = trader.registretionTs;
      _loadCachedDeals();
    } catch (e) {
      print('Error initializing loader: $e');
      final now = DateTime.now().millisecondsSinceEpoch;
      timestampOfLastDeal = now;
      startTimestamp = now - const Duration(days: 7).inMilliseconds;
    }
  }

  // تهيئة قاعدة Hive
  Future<void> _initHive() async {
    try {
      _box = await Hive.openBox<Map>(HIVE_BOX_NAME);
    } catch (e) {
      print('Error opening Hive box: $e');
      // يمكن محاولة فتح الصندوق مرة أخرى أو استخدام صندوق في الذاكرة
      _box = await Hive.openBox<Map>(HIVE_BOX_NAME);
    }
  }

  /// تحميل الصفقات المغلقة مع دعم التحميل التدريجي
  ///
  /// [batchSize] - عدد الصفقات المطلوب تحميلها في الدفعة
  /// [forceRefresh] - إذا كان يجب تجاهل البيانات المخزنة مؤقتًا
  Future<int> loadMoreDeals({
    int batchSize = MAX_DEALS_PER_BATCH,
    bool forceRefresh = false,
    bool loadNewDealsOnly = false,
  }) async {
    if (trader == null || isLoading || (!hasMoreData && !loadNewDealsOnly)) {
      return 0;
    }

    try {
      isLoading = true;
      int dealsLoaded = 0;
      _lastBatchSize = 0;

      // التحقق من وجود بيانات مخزنة
      if (newDeals.isEmpty && !forceRefresh) {
        await _loadCachedDeals();
        if (newDeals.isNotEmpty) {
          _loadedDealIds.addAll(newDeals.map((deal) => deal.dealId));
          _totalLoadedDeals = newDeals.length;

          // تحديث الطابع الزمني لآخر صفقة تم تحميلها
          if (loadNewDealsOnly) {
            // للصفقات الجديدة، نبدأ من الآن
            timestampOfLastDeal = DateTime.now().millisecondsSinceEpoch;
            startTimestamp =
                newDeals.map((d) => d.executionTimestamp).reduce(max);
          } else {
            // للصفقات القديمة، نستمر من حيث توقفنا
            timestampOfLastDeal =
                newDeals.map((d) => d.executionTimestamp).reduce(min);
          }
        }
      }

      // حساب نطاق التاريخ للتحميل
      int fromTs, toTs;

      if (loadNewDealsOnly) {
        // للصفقات الجديدة: من آخر صفقة محملة إلى الآن
        fromTs = newDeals.isEmpty
            ? trader.registretionTs
            : newDeals.map((d) => d.executionTimestamp).reduce(max);
        toTs = DateTime.now().millisecondsSinceEpoch;
      } else {
        // للصفقات القديمة: من تاريخ التسجيل إلى آخر صفقة محملة
        toTs = timestampOfLastDeal;
        // استخدم نافذة زمنية مناسبة (أسبوع) للحد من عدد الصفقات المُرجعة
        fromTs = max(toTs - const Duration(days: 7).inMilliseconds,
            trader.registretionTs);
      }

      // التحقق من اكتمال التحميل
      if (fromTs >= toTs && !loadNewDealsOnly) {
        hasMoreData = false;
        isLoading = false;
        if (onBatchLoaded != null) onBatchLoaded!(0, hasMoreData);
        return 0;
      }

      if (startTimestamp < trader.registretionTs && !loadNewDealsOnly) {
        reachedRegistrationDate = true;
        hasMoreData = false;
        isLoading = false;
        if (onBatchLoaded != null) onBatchLoaded!(0, hasMoreData);
        return 0;
      }

      print(
          "📊 Loading deals from ${DateTime.fromMillisecondsSinceEpoch(fromTs)} to ${DateTime.fromMillisecondsSinceEpoch(toTs)}");

      // التحميل التدريجي باستخدام throttling
      int requestsMade = 0;
      List<ProtoOADeal> batchDeals = [];

      while (dealsLoaded < batchSize &&
          hasMoreData &&
          requestsMade < MAX_REQUESTS_PER_BATCH) {
        // تأخير بين الطلبات لتجنب التحميل الزائد
        if (requestsMade > 0) {
          await Future.delayed(REQUEST_THROTTLE);
        }

        requestsMade++;
        final RemoteApi remoteAPI = trader.remoteApi;

        // طلب قائمة الصفقات من API
        final ProtoOADealListRes resp = await remoteAPI.sendDealList(
            trader.id, fromTs, toTs, DEALS_PER_PAGE);

        print("📦 Received ${resp.deal.length} deals in request $requestsMade");

        // تصفية الصفقات المغلقة فقط والتي لم يتم تحميلها من قبل
        final List<ProtoOADeal> dealsWithClose = resp.deal.where((d) {
          return d.closePositionDetail != null &&
              !_loadedDealIds.contains(d.dealId);
        }).toList();
        // print(
            // "-------------------------------------------------------------${dealsWithClose.length}");
        // إذا لم يتم العثور على صفقات جديدة في هذا الطلب
        if (dealsWithClose.isEmpty) {
          if (resp.hasMore) {
            DEALS_PER_PAGE += 50;
            // تحديث نطاق الزمن للطلب التالي
            if (loadNewDealsOnly) {
              // للصفقات الجديدة: نتحرك للأمام في الزمن
              fromTs = resp.deal.isNotEmpty
                  ? resp.deal.map((d) => d.executionTimestamp).reduce(max) + 1
                  : fromTs + const Duration(days: 1).inMilliseconds;
            } else {
              // للصفقات القديمة: نتحرك للخلف في الزمن
              toTs = resp.deal.isNotEmpty
                  ? resp.deal.map((d) => d.executionTimestamp).reduce(min) - 1
                  : toTs - const Duration(days: 1).inMilliseconds;
            }
            continue;
          } else {
            // لا توجد المزيد من البيانات للتحميل

            // print("----------------------------------${DateTime.fromMillisecondsSinceEpoch(trader.registretionTs)}"
            // );
            // إذا وصلنا إلى تاريخ التسجيل، توقف
            if (fromTs <= trader.registretionTs) {
              reachedRegistrationDate = true;
              hasMoreData = false;
              break;
            }
            // إذا كانت القائمة فارغة، قم بإنقاص fromTs
            fromTs = max(fromTs - const Duration(days: 30).inMilliseconds,
                trader.registretionTs);

            continue;
          }
        }

        // تحميل بيانات الرموز إذا لزم الأمر
        final symbolsToLoad = dealsWithClose
            .where((d) => trader.tree.symbol(d.symbolId)?.details == null)
            .map((d) => d.symbolId)
            .toSet();

        if (symbolsToLoad.isNotEmpty) {
          await remoteAPI.sendSymbolById(trader.id, symbolsToLoad.toList());
        }

        // تحميل مقاصة الصفقات
        try {
          await Future.wait(dealsWithClose.map((d) async {
            if (!dealOffsets.containsKey(d.dealId)) {
              final offsetResp =
                  await remoteAPI.sendDealOffsetList(trader.id, d.dealId);
              dealOffsets[d.dealId] = offsetResp.offsetting;
            }
            _loadedDealIds.add(d.dealId);
          }));
        } catch (e) {
          print("⚠️ Error loading deal offsets: $e");
          // نستمر بالرغم من الخطأ، لكن نسجل
        }

        // إضافة الصفقات المحملة إلى الدفعة
        batchDeals.addAll(dealsWithClose);
        dealsLoaded += dealsWithClose.length;

        // تحديث نطاق الزمن للطلب التالي
        if (loadNewDealsOnly) {
          // للصفقات الجديدة: نتحرك للأمام في الزمن
          fromTs = resp.deal.map((d) => d.executionTimestamp).reduce(max) + 1;
        } else {
          // للصفقات القديمة: نتحرك للخلف في الزمن
          toTs = resp.deal.map((d) => d.executionTimestamp).reduce(min) - 1;
        }

        // hasMoreData = resp.hasMore;
        DEALS_PER_PAGE = 100;

        // تخزين نقطة التوقف للمرة القادمة
        if (!loadNewDealsOnly) {
          timestampOfLastDeal = toTs;
        }

        // إذا وصلنا إلى حجم الدفعة المطلوب، نتوقف
        if (dealsLoaded >= batchSize) {
          break;
        }
      }

      // إضافة الصفقات المحملة إلى القائمة الرئيسية
      if (batchDeals.isNotEmpty) {
        if (loadNewDealsOnly) {
          // للصفقات الجديدة: أضف في البداية (أحدث)
          newDeals.insertAll(0, batchDeals);
          _filterDateTimeDeals.insertAll(0, batchDeals);
        } else {
          // للصفقات القديمة: أضف في النهاية (أقدم)
          newDeals.addAll(batchDeals);
          _filterDateTimeDeals.addAll(batchDeals);
        }

        // حفظ البيانات في التخزين المؤقت
        await _cacheDealData();

        // فرز الصفقات حسب الزمن (الأحدث أولاً)
        newDeals.sort(
            (a, b) => b.executionTimestamp.compareTo(a.executionTimestamp));
        _filterDateTimeDeals.sort(
            (a, b) => b.executionTimestamp.compareTo(a.executionTimestamp));

        _totalLoadedDeals += dealsLoaded;
        _lastBatchSize = dealsLoaded;
        _lastLoadTime = DateTime.now();
      }

      // إكمال التحميل
      print(
          "✅ Batch completed: loaded $dealsLoaded deals. Total: $_totalLoadedDeals. Has more: $hasMoreData");

      return dealsLoaded;
    } catch (e) {
      print("❌ Error loading deals: $e");
      return 0;
    } finally {
      isLoading = false;
      if (onBatchLoaded != null) onBatchLoaded!(_lastBatchSize, hasMoreData);
    }
  }

  void addNewDeals(List<ProtoOADeal> batchDeals) async {
    if (batchDeals.isEmpty) return;

    // تصفية الصفقات اللي تم تحميلها سابقاً
    final uniqueDeals =
        batchDeals.where((d) => !_loadedDealIds.contains(d.dealId)).toList();
    if (uniqueDeals.isEmpty) return;

    // تحديث قائمة الصفقات ومجموعة الـ IDs
    newDeals.insertAll(0, uniqueDeals);
    _filterDateTimeDeals.insertAll(0, uniqueDeals);
    _loadedDealIds.addAll(uniqueDeals.map((d) => d.dealId));

    // تحميل بيانات الرموز إذا كانت ناقصة
    final symbolsToLoad = uniqueDeals
        .where((d) => trader.tree.symbol(d.symbolId)?.details == null)
        .map((d) => d.symbolId)
        .toSet();

    if (symbolsToLoad.isNotEmpty) {
      await trader.remoteApi.sendSymbolById(trader.id, symbolsToLoad.toList());
    }

    // تحميل مقاصة الصفقات
    try {
      await Future.wait(uniqueDeals.map((d) async {
        if (!dealOffsets.containsKey(d.dealId)) {
          final offsetResp =
              await trader.remoteApi.sendDealOffsetList(trader.id, d.dealId);
          dealOffsets[d.dealId] = offsetResp.offsetting;
        }
      }));
    } catch (e) {
      print("⚠️ Error loading offsets in addNewDeals: $e");
    }

    // ترتيب الصفقات حسب التاريخ (الأحدث أولًا)
    // newDeals
    //     .sort((a, b) => b.executionTimestamp.compareTo(a.executionTimestamp));
    // _filterDateTimeDeals
    //     .sort((a, b) => b.executionTimestamp.compareTo(a.executionTimestamp));

    // تحديث عدد الصفقات
    _totalLoadedDeals = newDeals.length;

    // تحديث التخزين المحلي مباشرة
    await _cacheDealData();

    print('✅ Added ${uniqueDeals.length} new deals directly and cached.');
  }

  /// تحميل الصفقات الجديدة (منذ آخر تحميل)
  Future<int> loadNewDeals({int batchSize = 50}) async {
    return loadMoreDeals(batchSize: batchSize, loadNewDealsOnly: true);
  }

  /// تحميل كل الصفقات إلى تاريخ التسجيل (تنفيذ متقطع)
  Future<void> loadAllDealsProgressively({
    int batchSize = 100,
    Duration delay = const Duration(seconds: 1),
    Function(int totalLoaded, bool completed)? onProgress,
  }) async {
    int totalLoaded = 0;
    bool completed = false;

    while (hasMoreData && !reachedRegistrationDate) {
      int loaded = await loadMoreDeals(batchSize: batchSize);

      if (loaded == 0) {
        completed = true;
        break;
      }

      totalLoaded += loaded;

      if (onProgress != null) {
        onProgress(totalLoaded, false);
      }

      // تأخير بين الدفعات لتقليل الضغط
      await Future.delayed(delay);
    }

    completed = true;
    if (onProgress != null) {
      onProgress(totalLoaded, completed);
    }
  }

  /// تحميل الصفقات المخزنة محليًا
  Future<void> _loadCachedDeals() async {
    final traderId = GetIt.I<UserState>().selectedTrader.id;
    final cachedDeals = _box.get('deals_$traderId');

    if (cachedDeals != null) {
      print('📂 Loading ${(cachedDeals['deals'] as List).length} cached deals');

      try {
        final Map<String, dynamic> typedCachedDeals =
            Map<String, dynamic>.from(cachedDeals);

        // تحميل جميع الصفقات المخزنة دفعة واحدة
        final allDeals =
            List<ProtoOADeal>.from((typedCachedDeals['deals'] as List).map((d) {
          final Map<String, dynamic> dealMap = Map<String, dynamic>.from(d);

          // معالجة البيانات المفقودة
          if (dealMap['dealId'] == null) {
            dealMap['dealId'] = 0;
          }

          if (dealMap['closePositionDetail'] != null) {
            dealMap['closePositionDetail'] = Map<String, dynamic>.from(
                dealMap['closePositionDetail'] as Map);
          } else {
            dealMap['closePositionDetail'] = null;
          }

          // ضمان تحويل القيم الرقمية بشكل صحيح
          dealMap.forEach((key, value) {
            if (value == null &&
                (key.contains('Id') || key.contains('Timestamp'))) {
              dealMap[key] = 0;
            }
          });

          return ProtoOADeal.$parse(dealMap);
        }));

        // فرز حسب الزمن (الأحدث أولاً)
        allDeals.sort(
            (a, b) => b.executionTimestamp.compareTo(a.executionTimestamp));

        newDeals = allDeals;
        _filterDateTimeDeals = List.from(allDeals);

        // تحميل مقاصة الصفقات
        dealOffsets = Map<int, List<ProtoOADealOffset>>.from(
            (typedCachedDeals['offsets'] as Map).map((key, value) => MapEntry(
                int.parse(key.toString()),
                (value as List).map((o) {
                  final Map<String, dynamic> offsetMap =
                      Map<String, dynamic>.from(o);
                  offsetMap.forEach((k, v) {
                    if (v == null &&
                        (k.contains('Id') || k.contains('Timestamp'))) {
                      offsetMap[k] = 0;
                    }
                  });
                  return ProtoOADealOffset.$parse(offsetMap);
                }).toList())));

        print('✅ Successfully loaded cached deals');
      } catch (e) {
        print('❌ Error parsing cached deals: $e');
        newDeals = [];
        _filterDateTimeDeals = [];
        dealOffsets = {};
      }
    } else {
      print('ℹ️ No cached deals found');
    }
  }

  /// حفظ بيانات الصفقات في التخزين المؤقت
  Future<void> _cacheDealData() async {
    final traderId = GetIt.I<UserState>().selectedTrader.id;
    print('💾 Caching ${newDeals.length} deals for trader: $traderId');

    final rawCachedData = _box.get('deals_$traderId');
    Map<String, dynamic> cachedData = {};

    if (rawCachedData != null) {
      cachedData = Map<String, dynamic>.from(rawCachedData);
    }

    List<Map<String, dynamic>> existingDeals = [];
    Map<String, List<Map<String, dynamic>>> existingOffsets = {};

    if (cachedData.isNotEmpty) {
      if (cachedData['deals'] != null && cachedData['deals'] is List) {
        existingDeals = (cachedData['deals'] as List)
            .map((e) => Map<String, dynamic>.from(e as Map))
            .toList();
      }

      if (cachedData['offsets'] != null && cachedData['offsets'] is Map) {
        existingOffsets = Map<String, List<Map<String, dynamic>>>.from(
          (cachedData['offsets'] as Map).map((key, value) {
            return MapEntry(
              key.toString(),
              (value as List)
                  .map((e) => Map<String, dynamic>.from(e as Map))
                  .toList(),
            );
          }),
        );
      }
    }

    // استخراج معرفات الصفقات الموجودة
    final existingDealIds =
        existingDeals.map((d) => d['dealId'] as int?).whereType<int>().toSet();

    // إضافة الصفقات الجديدة فقط
    final newUniqueDeals =
        newDeals.where((d) => !existingDealIds.contains(d.dealId)).toList();
    final mergedDeals = [
      ...existingDeals,
      ...newUniqueDeals.map((d) => d.$payload())
    ];

    // دمج مقاصة الصفقات
    final Map<String, List<Map<String, dynamic>>> mergedOffsets = {
      ...existingOffsets,
      ...dealOffsets.map((key, value) =>
          MapEntry(key.toString(), value.map((o) => o.$payload()).toList()))
    };

    // تخزين البيانات
    await _box.put('deals_$traderId', {
      'deals': mergedDeals,
      'offsets': mergedOffsets,
      'lastUpdate': DateTime.now().millisecondsSinceEpoch,
    });

    print('✅ Successfully cached deals (merged)');
  }

  /// فلترة الصفقات حسب نطاق تاريخ
  void filterDealsByDateRange(DateTime startDate, DateTime endDate) {
    newDeals = _filterDateTimeDeals;
    final startTs = startDate.millisecondsSinceEpoch;
    final endTs = endDate.millisecondsSinceEpoch;

    final filteredDeals = newDeals.where((deal) {
      return deal.executionTimestamp >= startTs &&
          deal.executionTimestamp <= endTs;
    }).toList();

    filteredDeals
        .sort((a, b) => b.executionTimestamp.compareTo(a.executionTimestamp));
    newDeals = filteredDeals;
  }

  /// إعادة تعيين الحالة وحذف البيانات المخزنة
  void reset() {
    newDeals.clear();
    _filterDateTimeDeals.clear();
    dealOffsets.clear();
    _loadedDealIds.clear();

    timestampOfLastDeal = DateTime.now().millisecondsSinceEpoch;
    startTimestamp =
        DateTime.now().subtract(Duration(days: 7)).millisecondsSinceEpoch;

    isLoading = false;
    hasMoreData = true;
    reachedRegistrationDate = false;
    _totalLoadedDeals = 0;
    _lastBatchSize = 0;

    _box.delete('deals_${GetIt.I<UserState>().selectedTrader.id}');
  }

  void clearDeals() {
    newDeals.clear();
    _filterDateTimeDeals.clear();
    dealOffsets.clear();
    _loadedDealIds.clear();
    isLoading = false;
    hasMoreData = true;
    timestampOfLastDeal = DateTime.now().millisecondsSinceEpoch;
    startTimestamp =
        DateTime.now().subtract(Duration(days: 7)).millisecondsSinceEpoch;
  }

  /// حذف البيانات المخزنة محليًا فقط (مع الاحتفاظ بالبيانات المحملة حاليًا)
  void clearCache() {
    _box.delete('deals_${GetIt.I<UserState>().selectedTrader.id}');
  }

  /// فرز الصفقات حسب الترتيب المحدد
  void orderDataBy(String order) {
    switch (order.toLowerCase()) {
      case 'symbol':
        newDeals.sort((a, b) => a.symbolId.compareTo(b.symbolId));
        break;
      case 'deal':
        newDeals.sort((a, b) => a.dealId.compareTo(b.dealId));
        break;
      case 'type':
        newDeals.sort(
            (a, b) => a.tradeSide.toString().compareTo(b.tradeSide.toString()));
        break;
      case 'volume':
        newDeals.sort((a, b) => a.volume.compareTo(b.volume));
        break;
      case 'time':
        newDeals.sort(
            (a, b) => a.executionTimestamp.compareTo(b.executionTimestamp));
        break;
      case 'profit':
        newDeals.sort((a, b) => (a.closePositionDetail?.grossProfit ?? 0)
            .compareTo(b.closePositionDetail?.grossProfit ?? 0));
        break;
      default:
        // التصنيف الافتراضي (حسب الوقت تنازليًا - الأحدث أولاً)
        newDeals.sort(
            (a, b) => b.executionTimestamp.compareTo(a.executionTimestamp));
        break;
    }
  }

  /// حساب إجمالي الربح من جميع الصفقات المحملة
  int get totalProfit {
    return newDeals.fold(
      0,
      (sum, deal) => sum + (deal.closePositionDetail?.grossProfit ?? 0),
    );
  }

  /// حساب إجمالي العمولة من جميع الصفقات المحملة
  int get totalCommission {
    return newDeals.fold(
      0,
      (sum, deal) => sum + (deal.commission ?? 0),
    );
  }

  /// حساب إجمالي السواب من جميع الصفقات المحملة
  int get totalSwap {
    return newDeals.fold(
      0,
      (sum, deal) => sum + (deal.closePositionDetail?.swap ?? 0),
    );
  }

  /// حساب صافي الربح والخسارة
  int get netPnL {
    return totalProfit + totalSwap + totalCommission;
  }

  // إحصائيات التحميل

  /// الحصول على عدد الصفقات المخزنة محليًا
  int get localDealsCount {
    final cachedDeals =
        _box.get('deals_${GetIt.I<UserState>().selectedTrader.id}');
    if (cachedDeals != null) {
      return (cachedDeals['deals'] as List).length;
    }
    return 0;
  }

  /// الحصول على آخر تحديث للبيانات المحلية
  DateTime? get lastLocalUpdate {
    final cachedDeals =
        _box.get('deals_${GetIt.I<UserState>().selectedTrader.id}');
    if (cachedDeals != null) {
      final timestamp = cachedDeals['lastUpdate'] as int?;
      if (timestamp != null) {
        return DateTime.fromMillisecondsSinceEpoch(timestamp);
      }
    }
    return null;
  }

  /// عدد الصفقات المحملة في آخر عملية تحميل
  int get lastBatchSize => _lastBatchSize;

  /// إجمالي عدد الصفقات المحملة
  int get totalLoadedDeals => _totalLoadedDeals;

  /// وقت آخر تحميل
  DateTime? get lastLoadTime => _lastLoadTime;
}
