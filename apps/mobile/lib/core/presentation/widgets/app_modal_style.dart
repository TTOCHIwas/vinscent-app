// ignore: deprecated_member_use
import 'package:flutter/material.dart';

abstract final class AppModalStyle {
  static const cornerRadius = 28.0;
  static const sheetMaxWidth = 640.0;
  static const sheetMargin = 12.0;
  static const dialogMaxWidth = 400.0;
  static const dialogInset = 24.0;
  static const shape = RoundedRectangleBorder(
    borderRadius: BorderRadius.all(Radius.circular(cornerRadius)),
  );
  static const dialogConstraints = BoxConstraints(
    minWidth: dialogMaxWidth,
    maxWidth: dialogMaxWidth,
  );
}
