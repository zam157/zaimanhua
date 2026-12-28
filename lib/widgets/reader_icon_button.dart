import 'package:flutter/material.dart';

/// Keep Material 2 hover and splash circles inside compact reader toolbars.
class ReaderIconButton extends IconButton {
  const ReaderIconButton({
    super.key,
    required super.icon,
    required super.onPressed,
    super.tooltip,
  }) : super(splashRadius: 18);
}
