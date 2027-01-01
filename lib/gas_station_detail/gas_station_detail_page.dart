import 'dart:async';

import 'package:ecofuel/gas_station_detail/formatter/price_freshness_formatter.dart';
import 'package:ecofuel/gas_station_detail/formatter/station_service_formatter.dart';
import 'package:ecofuel/gas_station_detail/service/directions_launcher.dart';
import 'package:ecofuel/gas_station_detail/service/fuel_log_launcher.dart';
import 'package:ecofuel/gas_station_detail/widget/car_cost_note.dart';
import 'package:ecofuel/gas_station_detail/widget/freshness_note.dart';
import 'package:ecofuel/gas_station_detail/widget/headline_price.dart';
import 'package:ecofuel/gas_station_detail/widget/other_fuel_prices.dart';
import 'package:ecofuel/gas_station_detail/widget/route_bar.dart';
import 'package:ecofuel/gas_station_detail/widget/service_chips.dart';
import 'package:ecofuel/gas_station_list/enum/fuel_type.dart';
import 'package:ecofuel/gas_station_list/enum/search_radius.dart';
import 'package:ecofuel/gas_station_list/formatter/address_formatter.dart';
import 'package:ecofuel/gas_station_list/formatter/out_of_stock_formatter.dart';
import 'package:ecofuel/gas_station_list/model/gas_station.dart';
import 'package:ecofuel/gas_station_list/model/route_result.dart';
import 'package:ecofuel/gas_station_list/service/route_service.dart';
import 'package:ecofuel/gas_station_list/service/user_locator.dart';
import 'package:ecofuel/gas_station_list/widget/gas_station_card.dart';
import 'package:ecofuel/preferences/model/car.dart';
import 'package:ecofuel/price_history/service/price_history_service.dart';
import 'package:ecofuel/price_history/widget/price_history_section.dart';
import 'package:ecofuel/theme/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

/// Fiche d'une station, d'après l'artboard « Fiche station · éditoriale » :
/// le prix du carburant choisi en tête, les autres carburants et les services
/// dessous, l'itinéraire Google Maps à portée de pouce.
class GasStationDetailPage extends StatefulWidget {
  const GasStationDetailPage({
    super.key,
    required this.station,
    required this.fuel,
    required this.radius,
    required this.userCoordinates,
    this.locate,
    this.isCheapest = false,
    this.savedDeparture,
    this.departureLabel,
    this.car = const Car(),
    this.routeService = const RouteService(),
    this.directionsLauncher = const DirectionsLauncher(),
    this.fuelLogLauncher = const FuelLogLauncher(),
    this.priceHistory = const PriceHistoryService(),
    this.checkedAt,
    this.now,
  });

  final GasStation station;
  final FuelType fuel;
  final SearchRadius radius;

  /// Dernière position connue de l'utilisateur, `null` si elle ne l'est pas.
  final UserCoordinates? userCoordinates;

  /// Redemande la position : celle de la liste a pu vieillir depuis.
  final Future<UserCoordinates> Function()? locate;

  /// La moins chère de la zone pour [fuel] : la fiche le dit en surtitre.
  final bool isCheapest;

  /// Maison ou travail quand la recherche porte autour : la durée en part.
  /// L'itinéraire Google Maps, lui, part toujours de l'utilisateur.
  final UserCoordinates? savedDeparture;

  /// « depuis la maison », pour dire d'où part la durée.
  final String? departureLabel;

  final Car car;

  final RouteService routeService;

  final DirectionsLauncher directionsLauncher;
  final FuelLogLauncher fuelLogLauncher;
  final PriceHistoryService priceHistory;

  /// Dernier chargement des prix par l'application.
  final DateTime? checkedAt;

  /// N'existe que pour rendre l'ancienneté du relevé testable.
  final DateTime? now;

  /// Ouvre la fiche.
  static Future<void> open(
    BuildContext context, {
    required GasStation station,
    required FuelType fuel,
    required SearchRadius radius,
    required UserCoordinates? userCoordinates,
    Future<UserCoordinates> Function()? locate,
    bool isCheapest = false,
    UserCoordinates? savedDeparture,
    String? departureLabel,
    Car car = const Car(),
    RouteService routeService = const RouteService(),
    DateTime? checkedAt,
  }) {
    return Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => GasStationDetailPage(
          station: station,
          fuel: fuel,
          radius: radius,
          userCoordinates: userCoordinates,
          locate: locate,
          isCheapest: isCheapest,
          savedDeparture: savedDeparture,
          departureLabel: departureLabel,
          car: car,
          routeService: routeService,
          checkedAt: checkedAt,
        ),
      ),
    );
  }

  @override
  State<GasStationDetailPage> createState() => _GasStationDetailPageState();
}

class _GasStationDetailPageState extends State<GasStationDetailPage> {
  static const EdgeInsets _gutter = EdgeInsets.symmetric(horizontal: 26);

  static final NumberFormat _priceFormat = NumberFormat('0.000', 'fr_FR');
  static final NumberFormat _distanceFormat = NumberFormat('0.#', 'fr_FR');

  /// Trajet en voiture, inconnu tant que le calcul n'a pas répondu.
  RouteResult? _route;

  static const Duration _locateLimit = Duration(seconds: 10);

  /// Une réponse plus ancienne ne doit pas remplacer la dernière demandée.
  int _lastRequest = 0;

  UserCoordinates? _routeStart;

  /// Un toucher n'attend pas le GPS : le point suivi en direct répond aussitôt.
  static const Duration _tapLimit = Duration(milliseconds: 300);

  /// Une position trop vague ne donne aucune durée, plutôt qu'une fausse.
  bool _isPositionRough = false;

  int? get _routeMinutes => _route?.durationInMinutes.ceil();

  GasStation get _station => widget.station;

  double get _distanceInKm =>
      _route?.distanceInKm ?? _station.travelDistanceInKm;

  @override
  void initState() {
    super.initState();

    _loadRouteDuration();
  }

  /// La durée s'affiche aussitôt depuis la dernière position connue ; si elle
  /// n'est pas précise, une meilleure la corrige en arrière-plan.
  Future<void> _loadRouteDuration() async {
    if (widget.savedDeparture case final UserCoordinates departure) {
      return _showRouteFrom(departure);
    }

    final UserCoordinates? known = widget.userCoordinates;
    final bool isUsable = known != null && !known.isRough;

    if (isUsable) {
      unawaited(_showRouteFrom(known));

      if (known.isPrecise) {
        return;
      }
    }

    final UserCoordinates? fresh = await _askPosition();

    if (fresh == null || !mounted) {
      return;
    }

    if (fresh.isRough) {
      setState(() => _isPositionRough = !isUsable);
    } else if (!isUsable || fresh.isPrecise) {
      await _showRouteFrom(fresh);
    }
  }

  Future<UserCoordinates?> _askPosition({Duration limit = _locateLimit}) async {
    try {
      return await widget.locate?.call().timeout(limit);
    } catch (_) {
      return null;
    }
  }

  /// La durée n'est qu'un complément : en cas d'échec, la fiche s'en passe.
  Future<void> _showRouteFrom(UserCoordinates start) async {
    final int request = ++_lastRequest;
    _routeStart = widget.savedDeparture == null ? start : null;

    try {
      final RouteResult route = await widget.routeService.fetchRoute(
        start: start,
        destinationLatitude: _station.latitude,
        destinationLongitude: _station.longitude,
      );

      if (mounted && request == _lastRequest) {
        setState(() => _route = route);
      }
    } catch (_) {
      return;
    }
  }

  Future<void> _openDirections() async {
    final UserCoordinates? start =
        await _askPosition(limit: _tapLimit) ??
        _routeStart ??
        widget.userCoordinates;

    final bool opened = await widget.directionsLauncher.open(
      _station,
      start: start == null || start.isRough ? null : start,
    );

    if (!opened) {
      _say('Impossible d\'ouvrir Google Maps.');
    }
  }

  Future<void> _openFuelLog() async {
    if (!await widget.fuelLogLauncher.open(_station)) {
      _say('Impossible d\'ouvrir le carnet de pleins.');
    }
  }

  void _say(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    }
  }

  String get _eyebrow {
    final fuel = widget.fuel.label;

    if (widget.isCheapest) {
      return '$fuel · la moins chère à moins de ${widget.radius.label}'
          .toUpperCase();
    }

    return '$fuel · à ${_distanceFormat.format(_distanceInKm)} km'
        .toUpperCase();
  }

  String get _fullAddress {
    final locality = [
      if (_station.postalCode != null) _station.postalCode,
      _station.city,
    ].join(' ');

    return '${AddressFormatter.format(_station.address)}, $locality';
  }

  String get _accessLine {
    return [
      '${_distanceFormat.format(_distanceInKm)} km',
      if (_routeMinutes != null)
        [
          'env. $_routeMinutes min',
          ?widget.departureLabel,
          'sans bouchons',
        ].join(' '),
      if (_isPositionRough) 'durée inconnue, position trop approximative',
      if (_station.isOpen24h)
        'ouvert 24h/24'
      else if (_station.closingTime != null)
        'ouvert jusqu\'à ${_station.closingTime}'
      else if (_station.isClosed)
        'fermé',
    ].join(' · ');
  }

  @override
  Widget build(BuildContext context) {
    final price = _station.priceFor(widget.fuel);
    final updatedAt = _station.priceUpdatedAtFor(widget.fuel);
    final services = StationServiceFormatter.labelsFor(_station);

    return Scaffold(
      backgroundColor: context.colors.background,
      body: SafeArea(
        bottom: false,
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(14, 4, 14, 0),
                    child: TextButton.icon(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.chevron_left),
                      label: const Text('Retour'),
                      style: TextButton.styleFrom(
                        foregroundColor: context.colors.primary,
                        textStyle: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                  Padding(
                    padding: _gutter.copyWith(top: 14, bottom: 26),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 12,
                      children: [
                        Text(
                          _eyebrow,
                          style: GoogleFonts.ibmPlexMono(
                            fontSize: 11,
                            letterSpacing: 11 * 0.14,
                            color: context.colors.onSurfaceFaint,
                          ),
                        ),
                        HeadlinePrice(
                          price: price != null
                              ? _priceFormat.format(price)
                              : '—',
                        ),
                        if (price == null && _station.isOutOfStock(widget.fuel))
                          Text(
                            OutOfStockFormatter.format(
                              _station.outOfStockSinceFor(widget.fuel),
                              now: widget.now ?? DateTime.now(),
                            ),
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: context.colors.warning,
                            ),
                          ),
                        Text(
                          GasStationCard.titleFor(_station),
                          style: TextStyle(
                            fontSize: 25,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 25 * -0.02,
                            color: context.colors.onSurface,
                          ),
                        ),
                        Text(
                          '$_fullAddress\n$_accessLine',
                          style: TextStyle(
                            fontSize: 14,
                            height: 1.45,
                            color: context.colors.onSurfaceSubtle,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            SliverFillRemaining(
              hasScrollBody: false,
              child: Container(
                decoration: BoxDecoration(
                  color: context.colors.surface,
                  border: Border(
                    top: BorderSide(color: context.colors.outline),
                  ),
                ),
                padding: _gutter.copyWith(top: 20, bottom: 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 20,
                  children: [
                    if (price != null)
                      CarCostNote(
                        car: widget.car,
                        pricePerLitre: price,
                        roadDistanceInKm: _route?.distanceInKm,
                      ),
                    if (price != null || updatedAt != null)
                      PriceHistorySection(
                        station: _station,
                        fuel: widget.fuel,
                        service: widget.priceHistory,
                        now: widget.now,
                      ),
                    OtherFuelPrices(
                      station: _station,
                      selectedFuel: widget.fuel,
                      priceFormat: _priceFormat,
                    ),
                    if (services.isNotEmpty) ServiceChips(labels: services),
                    if (updatedAt != null)
                      FreshnessNote(
                        isOld: _station.hasOldPrice(widget.fuel),
                        check: switch (widget.checkedAt) {
                          null => null,
                          final DateTime at =>
                            PriceFreshnessFormatter.formatCheck(at),
                        },
                        text: PriceFreshnessFormatter.format(
                          updatedAt,
                          now: widget.now ?? DateTime.now(),
                        ),
                      ),
                    if (widget.fuelLogLauncher.isAvailable)
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: _openFuelLog,
                          style: OutlinedButton.styleFrom(
                            foregroundColor: context.colors.primary,
                            minimumSize: const Size(0, 48),
                          ),
                          icon: const Icon(Icons.edit_note),
                          label: const Text('J\'ai fait le plein'),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: RouteBar(
        minutes: widget.savedDeparture == null ? _routeMinutes : null,
        onPressed: _openDirections,
      ),
    );
  }
}
