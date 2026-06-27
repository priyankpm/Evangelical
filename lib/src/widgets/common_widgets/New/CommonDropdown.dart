// common_dropdown.dart
import 'package:flutter/material.dart';
import '../../../styles/res/app_themes.dart';

class CommonDropdown extends StatefulWidget {
  final String hint;
  final String? value;
  final List<String> items;
  final Function(String?)? onChanged;
  final AppThemes themes;
  final double? width;

  const CommonDropdown({
    super.key,
    required this.hint,
    required this.value,
    required this.items,
    required this.onChanged,
    required this.themes,
    this.width = 85,
  });

  @override
  CommonDropdownState createState() => CommonDropdownState();
}

class CommonDropdownState extends State<CommonDropdown> {
  final LayerLink _layerLink = LayerLink();
  OverlayEntry? _overlayEntry;
  bool _isOpen = false;

  @override
  void dispose() {
    _removeOverlay();
    super.dispose();
  }

  void _removeOverlay() {
    _overlayEntry?.remove();
    _overlayEntry = null;
    _isOpen = false;
  }

  void _toggleDropdown() {
    if (widget.onChanged == null) return;

    if (_isOpen) {
      _removeOverlay();
    } else {
      _showDropdown();
    }
  }

  void _showDropdown() {
    final renderBox = context.findRenderObject() as RenderBox;
    final size = renderBox.size;
    final offset = renderBox.localToGlobal(Offset.zero);

    _overlayEntry = OverlayEntry(
      builder: (context) => GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTap: _removeOverlay,
        child: SizedBox(
          width: MediaQuery.of(context).size.width,
          height: MediaQuery.of(context).size.height,
          child: Stack(
            children: [
              Positioned(
                left: offset.dx,
                top: offset.dy + size.height + 4,
                width: size.width,
                child: CompositedTransformFollower(
                  link: _layerLink,
                  showWhenUnlinked: false,
                  offset: Offset(0, size.height + 4),
                  child: Material(
                    elevation: 2,
                    borderRadius: BorderRadius.circular(8),
                    color: widget.themes.pureWhite,
                    child: Container(
                      constraints: BoxConstraints(
                        maxHeight: 200,
                        minWidth: size.width,
                      ),
                      decoration: BoxDecoration(
                        color: widget.themes.pureWhite,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: ListView.builder(
                        padding: EdgeInsets.zero,
                        shrinkWrap: true,
                        itemCount: widget.items.length,
                        itemBuilder: (context, index) {
                          final item = widget.items[index];
                          return InkWell(
                            onTap: () {
                              widget.onChanged?.call(item);
                              _removeOverlay();
                            },
                            child: Container(
                              height: 40,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                              ),
                              decoration: BoxDecoration(
                                color: widget.value == item
                                    ? widget.themes.grey100
                                    : Colors.white,
                                borderRadius: index == 0
                                    ? const BorderRadius.only(
                                        topLeft: Radius.circular(8),
                                        topRight: Radius.circular(8),
                                      )
                                    : index == widget.items.length - 1
                                    ? const BorderRadius.only(
                                        bottomLeft: Radius.circular(8),
                                        bottomRight: Radius.circular(8),
                                      )
                                    : null,
                              ),
                              child: Align(
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  item,
                                  style: TextStyle(
                                    color: widget.themes.black120,
                                    fontSize: 14,
                                    fontWeight: widget.value == item
                                        ? FontWeight.w600
                                        : FontWeight.normal,
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    Overlay.of(context).insert(_overlayEntry!);
    _isOpen = true;
  }

  @override
  Widget build(BuildContext context) {
    return CompositedTransformTarget(
      link: _layerLink,
      child: GestureDetector(
        onTap: _toggleDropdown,
        child: Container(
          width: widget.width,
          height: 48,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: widget.onChanged == null
                ? widget.themes.blackPure.withOpacity(0.1)
                : widget.themes.pureWhite,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: widget.themes.blackPure,
              width: 1,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                widget.value ?? widget.hint,
                style: TextStyle(
                  color: widget.value != null
                      ? widget.themes.black120
                      : widget.themes.grey100,
                  fontSize: 14,
                  fontWeight: widget.value != null
                      ? FontWeight.w500
                      : FontWeight.normal,
                ),
              ),
              Icon(
                _isOpen ? Icons.arrow_drop_up : Icons.arrow_drop_down,
                color: widget.themes.blackPure,
                size: 20,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
