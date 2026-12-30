import 'package:web/web.dart';

/// Le site pose ce témoin quand le compte a le carnet de pleins.
bool hasFuelLog() => document.cookie
    .split(';')
    .any((cookie) => cookie.trim().startsWith('ecofuel_carnet='));
