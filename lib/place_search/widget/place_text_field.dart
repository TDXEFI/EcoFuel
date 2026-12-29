import 'package:ecofuel/place_search/model/place_query.dart';
import 'package:ecofuel/theme/app_colors.dart';
import 'package:flutter/material.dart';

class PlaceTextField extends StatelessWidget {
  const PlaceTextField({
    super.key,
    required this.query,
    required this.hintText,
    this.autofocus = false,
  });

  final PlaceQuery query;
  final String hintText;
  final bool autofocus;

  @override
  Widget build(BuildContext context) => TextField(
    controller: query.controller,
    onChanged: query.onChanged,
    autofocus: autofocus,
    textInputAction: TextInputAction.search,
    decoration: InputDecoration(
      hintText: hintText,
      prefixIcon: const Icon(Icons.search),
      suffixIcon: query.isLoading
          ? const Padding(
              padding: EdgeInsets.all(14),
              child: SizedBox.square(
                dimension: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            )
          : null,
      filled: true,
      fillColor: context.colors.surfaceMuted,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
    ),
  );
}
