import 'dart:async';

import 'package:ecofuel/place_search/model/search_place.dart';
import 'package:ecofuel/place_search/service/place_search_service.dart';
import 'package:flutter/widgets.dart';

/// La saisie d'un lieu et les propositions qui lui répondent.
class PlaceQuery extends ChangeNotifier {
  PlaceQuery(this._service);

  /// Attente après la dernière frappe : interroger le service à chaque lettre
  /// gaspillerait des appels dont la réponse serait aussitôt périmée.
  static const Duration _debounce = Duration(milliseconds: 350);

  final PlaceSearchService _service;

  final TextEditingController controller = TextEditingController();

  Timer? _timer;

  /// Numéro de la dernière recherche lancée : une réponse plus ancienne,
  /// arrivée en retard, est ignorée.
  int _searchId = 0;

  String text = '';
  bool isLoading = false;
  bool hasFailed = false;
  List<SearchPlace> places = const [];

  void onChanged(String value) {
    _timer?.cancel();
    text = value;
    notifyListeners();

    _timer = Timer(_debounce, () => _search(value));
  }

  void clear() {
    _timer?.cancel();
    _searchId++;
    controller.clear();
    text = '';
    isLoading = false;
    hasFailed = false;
    places = const [];
    notifyListeners();
  }

  Future<void> _search(String value) async {
    final int searchId = ++_searchId;

    isLoading = true;
    hasFailed = false;
    notifyListeners();

    List<SearchPlace> found = const [];
    bool failed = false;

    try {
      found = await _service.search(value);
    } catch (_) {
      failed = true;
    }

    if (searchId != _searchId) {
      return;
    }

    places = found;
    hasFailed = failed;
    isLoading = false;
    notifyListeners();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _searchId = -1;
    controller.dispose();

    super.dispose();
  }
}
