import 'package:flutter/material.dart';

Color? parseTagColor(String? hex) {
  if (hex == null || hex.length < 7 || !hex.startsWith('#')) return null;
  final value = int.tryParse(hex.substring(1), radix: 16);
  if (value == null) return null;
  return Color(0xFF000000 | value);
}

const tagPresetColors = [
  '#22c55e',
  '#ef4444',
  '#3b82f6',
  '#f59e0b',
  '#8b5cf6',
  '#64748b',
];
