import 'dart:convert';
import 'package:ctrader_example_app/main.dart';
import 'package:ctrader_example_app/models/asset_data.dart';
import 'package:ctrader_example_app/models/symbol_data.dart';
import 'package:ctrader_example_app/models/trader_data.dart';
import 'package:ctrader_example_app/remote/proto.dart' as proto;
import 'package:ctrader_example_app/services/local_storage_service.dart';

class SymbolsTree {
  SymbolsTree(this.trader);

  final TraderData trader;
  final Map<int, AssetClassData> _classes = <int, AssetClassData>{};
  final List<SymbolCategoryData> _categories = <SymbolCategoryData>[];
  final Map<int, SymbolData> _symbols = <int, SymbolData>{};
  final Map<int, AssetData> _assets = <int, AssetData>{};
  final Set<int> _favoriteIds = <int>{};
  final Map<int, List<proto.ProtoOADynamicLeverageTier>> _leverages =
      <int, List<proto.ProtoOADynamicLeverageTier>>{};
  final Set<int> _collapsedCategoris = <int>{};

  Iterable<AssetClassData> get assetClasses => _classes.values;

  AssetClassData? assetClass(int? id) =>
      _classes.containsKey(id) ? _classes[id] : null;
  SymbolCategoryData? symbolCategory(int? id) {
    if (id != null &&
        _categories.any((SymbolCategoryData cat) => cat.id == id)) {
      return _categories.firstWhere((SymbolCategoryData cat) => cat.id == id);
    } else {
      return null;
    }
  }

  SymbolData? symbol(int? id) => _symbols.containsKey(id) ? _symbols[id] : null;
  AssetData? asset(int? id) => _assets.containsKey(id) ? _assets[id] : null;
  Iterable<int> get favoriteSymbolIds => _favoriteIds;
  Iterable<SymbolData> get favoriteSymbols {
    final List<SymbolData> symbols = <SymbolData>[];

    for (final int id in _favoriteIds) {
      final SymbolData? symbol = this.symbol(id);
      if (symbol != null) symbols.add(symbol);
    }

    return symbols;
  }

  SymbolData? symbolByAssetPair(int firstAssetId, int secondAssetId) {
    for (final SymbolData symbol in _symbols.values) {
      if (symbol.baseAssetId == firstAssetId &&
          symbol.quoteAssetId == secondAssetId) return symbol;
      if (symbol.baseAssetId == secondAssetId &&
          symbol.quoteAssetId == firstAssetId) return symbol;
    }

    return null;
  }

  void handleAssetsResponse(List<proto.ProtoOAAsset> assets) {
    _assets.clear();
    for (final proto.ProtoOAAsset a in assets) {
      _assets[a.assetId] = AssetData.fromProto(this, a);
    }
  }

  void updateAssetsResponse(List<proto.ProtoOAAsset> assets) {
    for (final proto.ProtoOAAsset a in assets) {
      _assets[a.assetId] = AssetData.fromProto(this, a);
    }
  }

  void handleAssetClassResponse(List<proto.ProtoOAAssetClass> classes) {
    _classes.clear();
    for (final proto.ProtoOAAssetClass c in classes) {
      _classes[c.id] = AssetClassData.fromProto(this, c);
    }
  }

  void updateAssetClassResponse(List<proto.ProtoOAAssetClass> classes) {
    for (final proto.ProtoOAAssetClass c in classes) {
      _classes[c.id] = AssetClassData.fromProto(this, c);
    }
  }

  void handleSymbolCategoryResponse(
      List<proto.ProtoOASymbolCategory> categories) {
    _categories.clear();

    categories
        .sort((proto.ProtoOASymbolCategory a, proto.ProtoOASymbolCategory b) {
      if (a.sortingNumber == null || b.sortingNumber == null) return 0;

      return a.sortingNumber!.compareTo(b.sortingNumber!);
    });

    for (final proto.ProtoOASymbolCategory c in categories) {
      final SymbolCategoryData category = SymbolCategoryData.fromProto(c);
      _categories.add(category);
      assetClass(c.assetClassId)?.addCategory(category);
    }
  }

  void updateSymbolCategoryResponse(
      List<proto.ProtoOASymbolCategory> categories) {
    // تحويل القائمة الحالية إلى خريطة لسهولة الوصول حسب ID
    final Map<int, SymbolCategoryData> existingMap = {
      for (final c in _categories) c.id: c
    };

    for (final proto.ProtoOASymbolCategory protoCat in categories) {
      final SymbolCategoryData? existing = existingMap[protoCat.id];

      if (existing != null) {
        // تحديث الاسم فقط (إذا احتجت تحديث خصائص إضافية، يمكن إضافتها هنا)
        existing.name = protoCat.name;
      } else {
        // إضافة فئة جديدة
        final SymbolCategoryData newCategory =
            SymbolCategoryData.fromProto(protoCat);
        _categories.add(newCategory);
        assetClass(protoCat.assetClassId)?.addCategory(newCategory);
      }
    }

    // الترتيب حسب sortingNumber
    _categories.sort((a, b) {
      final num sortA =
          categories.firstWhere((e) => e.id == a.id).sortingNumber ?? 0;
      final num sortB =
          categories.firstWhere((e) => e.id == b.id).sortingNumber ?? 0;
      return sortA.compareTo(sortB);
    });
  }

  void handleSymbolsResponse(List<proto.ProtoOALightSymbol> symbols) {
    var _storageService =
        LocalStorageService.getInstance<String>(boxName: 'trader_data');
    _symbols.clear();
    for (final proto.ProtoOALightSymbol s in symbols) {
      final SymbolCategoryData? category = symbolCategory(s.symbolCategoryId);
      if (category != null) {
        SymbolData symbol = SymbolData.fromLight(category, s);
        var data = _storageService.get(s.symbolId.toString());
        if (data != null) {
          var model = jsonDecode(data);
          symbol.bid = int.tryParse(model["bid"].toString());
          symbol.ask = int.tryParse(model["ask"].toString());
          // final Map<String, dynamic> details = {};
          // (model['details'] as Map).forEach((key, value) {
          //   details[key.toString()] = value;
          // });
          // final detailsData = proto.ProtoOASymbol(
          //   model['symbolId'],
          //   details['digits'] ?? 0,
          //   details['pipPosition'] ?? 0,
          // )
          //   ..measurementUnits = details['measurementUnits'] ?? ''
          //   ..minVolume = details['minVolume'] ?? 0
          //   ..maxVolume = details['maxVolume'] ?? 0
          //   ..stepVolume = details['stepVolume'] ?? 0;

          // symbol.details = SymbolDetailsData(symbol, detailsData);
          // log("------------------------------------------${jsonDecode(data)}");
        }
        _symbols[s.symbolId] = symbol;
        category.addSymbol(symbol);
      }
    }
  }

  void updateSymbolsResponse(List<proto.ProtoOALightSymbol> symbols) {
    for (final proto.ProtoOALightSymbol protoSymbol in symbols) {
      final SymbolCategoryData? category =
          symbolCategory(protoSymbol.symbolCategoryId);
      if (category == null) continue;

      final existing = _symbols[protoSymbol.symbolId];

      if (existing != null) {
        // تحديث الخصائص المطلوبة داخل SymbolData
        existing.updateFromLight(protoSymbol);
      } else {
        // رمز جديد
        final SymbolData newSymbol =
            SymbolData.fromLight(category, protoSymbol);
        _symbols[protoSymbol.symbolId] = newSymbol;
        category.addSymbol(newSymbol);
      }
    }
  }

  void restoreFavoriteSymbols(Iterable<int> ids) {
    _favoriteIds.clear();
    _favoriteIds.addAll(ids);

    for (final int id in _favoriteIds) {
      symbol(id)?.isFavorite = true;
    }
  }

  void addFavoriteSymbol(int symbolId) {
    _symbols[symbolId]!.isFavorite = true;
    _favoriteIds.add(symbolId);
  }

  void removeFavoriteSymbol(int symbolId) {
    _favoriteIds.remove(symbolId);
    _symbols[symbolId]!.isFavorite = false;
  }

  bool isFavorite(int symbolId) => _favoriteIds.contains(symbolId);
  void toggleFavoriteSymbol(int symbolId) => isFavorite(symbolId)
      ? removeFavoriteSymbol(symbolId)
      : addFavoriteSymbol(symbolId);

  bool hasLeverage(int leverageId) => _leverages.containsKey(leverageId);
  void addLeverage(proto.ProtoOADynamicLeverage leverage) =>
      _leverages[leverage.leverageId] = leverage.tiers;
  List<proto.ProtoOADynamicLeverageTier>? leveragesBy(int? id) =>
      _leverages[id];

  Iterable<int> get collapsedCategories => _collapsedCategoris;
  bool isCategoryCollapsed(int? id) => _collapsedCategoris.contains(id);
  void collapseCategory(int? id) =>
      id != null ? _collapsedCategoris.add(id) : null;
  void expandCategory(int? id) =>
      id != null ? _collapsedCategoris.remove(id) : null;
  void toggleCategory(int? id) =>
      isCategoryCollapsed(id) ? expandCategory(id) : collapseCategory(id);
  void restoreCollapsedCategories(Iterable<int> ids) =>
      _collapsedCategoris.addAll(ids);

  Iterable<SymbolData> findSymbolForSimultaneousTrading(
      {required String name}) {
    final Set<SymbolData> result = <SymbolData>{};
    for (final SymbolData symbol in _symbols.values) {
      if (symbol.name == name) result.add(symbol);
    }

    if (name.length > 5) {
      RegExp regExp = RegExp(r'^' + name.substring(0, 6) + r'$');
      for (final SymbolData symbol in _symbols.values) {
        if (regExp.hasMatch(symbol.name)) result.add(symbol);
      }

      regExp = RegExp(
          r'^' + name.substring(0, 3) + '/' + name.substring(3, 6) + r'$');
      for (final SymbolData symbol in _symbols.values) {
        if (regExp.hasMatch(symbol.name)) result.add(symbol);
      }

      regExp = RegExp(r'^' + name.substring(0, 6));
      for (final SymbolData symbol in _symbols.values) {
        if (regExp.hasMatch(symbol.name)) result.add(symbol);
      }
    }

    for (final List<String> item in SYMBOL_PAIRS) {
      name = name.replaceAll(RegExp(r'[^a-zA-Z0-9]'), '').toUpperCase();
      if (item.contains(name)) {
        for (final SymbolData symbol in _symbols.values) {
          final String nameToCheck =
              symbol.name.replaceAll(RegExp(r'[^a-zA-Z0-9]'), '').toUpperCase();
          if (item.contains(nameToCheck)) result.add(symbol);
        }
      }
    }

    return result;
  }
}

class AssetClassData {
  AssetClassData(this.tree, this.id, this.name);
  AssetClassData.fromProto(this.tree, proto.ProtoOAAssetClass assetClass)
      : id = assetClass.id,
        name = assetClass.name ?? 'NO_NAME';

  final SymbolsTree tree;
  final int id;
  final String name;
  final List<SymbolCategoryData> categories = <SymbolCategoryData>[];

  void addCategory(SymbolCategoryData category) {
    category.assetClass = this;
    categories.add(category);
  }

  TraderData get trader => tree.trader;
  bool get hasSymbols => categories.any((SymbolCategoryData c) => c.hasSymbols);
  bool get hasEnabledSymbols =>
      categories.any((SymbolCategoryData c) => c.hasEnabledSymbols);
  List<SymbolData> get symbols => categories.fold(<SymbolData>[],
          (List<SymbolData> prev, SymbolCategoryData cat) {
        prev.addAll(cat.symbols);
        return prev;
      });
}

class SymbolCategoryData {
  SymbolCategoryData(this.id, this.name, this.assetClass);
  SymbolCategoryData.fromProto(proto.ProtoOASymbolCategory category)
      : id = category.id,
        name = category.name;

  final int id;
  String name;
  late AssetClassData assetClass;
  final List<SymbolData> symbols = <SymbolData>[];

  SymbolsTree get tree => assetClass.tree;
  TraderData get trader => assetClass.trader;
  bool get isCollapsed => tree.isCategoryCollapsed(id);

  bool get hasSymbols => symbols.isNotEmpty;
  bool get hasEnabledSymbols => symbols.any((SymbolData s) => s.enabled);
  void addSymbol(SymbolData symbol) {
    symbols.add(symbol);
  }
}
