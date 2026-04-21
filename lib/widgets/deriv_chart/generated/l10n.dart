// GENERATED CODE - DO NOT MODIFY BY HAND
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'intl/messages_all.dart';


class ExampleLocalization {
  ExampleLocalization();

  static ExampleLocalization? _current;

  static ExampleLocalization get current {
    assert(_current != null,
        'No instance of ExampleLocalization was loaded. Try to initialize the ExampleLocalization delegate before accessing ExampleLocalization.current.');
    return _current!;
  }

  static const AppLocalizationDelegate delegate = AppLocalizationDelegate();

  static Future<ExampleLocalization> load(Locale locale) {
    final name = (locale.countryCode?.isEmpty ?? false)
        ? locale.languageCode
        : locale.toString();
    final localeName = Intl.canonicalizedLocale(name);
    return initializeMessages(localeName).then((_) {
      Intl.defaultLocale = localeName;
      final instance = ExampleLocalization();
      ExampleLocalization._current = instance;

      return instance;
    });
  }

  static ExampleLocalization of(BuildContext context) {
    final instance = ExampleLocalization.maybeOf(context);
    assert(instance != null,
        'No instance of ExampleLocalization present in the widget tree. Did you add ExampleLocalization.delegate in localizationsDelegates?');
    return instance!;
  }

  static ExampleLocalization? maybeOf(BuildContext context) {
    return Localizations.of<ExampleLocalization>(context, ExampleLocalization);
  }
}

class AppLocalizationDelegate
    extends LocalizationsDelegate<ExampleLocalization> {
  const AppLocalizationDelegate();

  List<Locale> get supportedLocales {
    return const <Locale>[
      Locale.fromSubtags(languageCode: 'en'),
      Locale.fromSubtags(languageCode: 'es'),
    ];
  }

  @override
  bool isSupported(Locale locale) => _isSupported(locale);
  @override
  Future<ExampleLocalization> load(Locale locale) =>
      ExampleLocalization.load(locale);
  @override
  bool shouldReload(AppLocalizationDelegate old) => false;

  bool _isSupported(Locale locale) {
    for (var supportedLocale in supportedLocales) {
      if (supportedLocale.languageCode == locale.languageCode) {
        return true;
      }
    }
    return false;
  }
}
