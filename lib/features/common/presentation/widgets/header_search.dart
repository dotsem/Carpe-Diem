import 'dart:math' as math;

import 'package:carpe_diem/features/common/presentation/widgets/header_search_controller.dart';
import 'package:dotmaterial/dotmaterial.dart';
import 'package:flutter/material.dart';

/// Search icon for a screen header that opens a floating search bar right below it.
class HeaderSearch extends StatefulWidget {
  final HeaderSearchController search;
  final String hintText;
  final ValueChanged<String> onChanged;
  final ValueChanged<String> onSubmitted;
  final VoidCallback onClose;

  const HeaderSearch({
    required this.search,
    required this.hintText,
    required this.onChanged,
    required this.onSubmitted,
    required this.onClose,
    super.key,
  });

  @override
  State<HeaderSearch> createState() => _HeaderSearchState();
}

class _HeaderSearchState extends State<HeaderSearch> {
  static const double _barWidth = 360;

  final _link = LayerLink();

  @override
  Widget build(BuildContext context) {
    return CompositedTransformTarget(
      link: _link,
      child: OverlayPortal(
        controller: widget.search.portal,
        // why: the overlay passes tight full-screen constraints; Align loosens them so the bar keeps its own size
        overlayChildBuilder: (context) => Align(
          alignment: Alignment.topLeft,
          child: CompositedTransformFollower(
            link: _link,
            targetAnchor: Alignment.bottomRight,
            followerAnchor: Alignment.topRight,
            offset: const Offset(0, 8),
            child: SizedBox(
              width: math.min(_barWidth, MediaQuery.sizeOf(context).width - 32),
              child: Material(
                elevation: 4,
                borderRadius: BorderRadius.circular(12),
                child: FuzzySearchBar(
                  controller: widget.search.text,
                  focusNode: widget.search.focus,
                  hintText: widget.hintText,
                  onChanged: widget.onChanged,
                  onSubmitted: widget.onSubmitted,
                ),
              ),
            ),
          ),
        ),
        child: IconButton(
          onPressed: () =>
              widget.search.isOpen ? widget.onClose() : widget.search.open(),
          icon: Icon(widget.search.isOpen ? Icons.search_off : Icons.search),
          tooltip: 'Search (/)',
        ),
      ),
    );
  }
}
