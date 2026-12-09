import 'package:flutter/material.dart';

IconData interventionIconFor(String intervention) {
  final name = intervention.toLowerCase();
  if (name.contains('cardiac') || name.contains('heart') || name.contains('ecg') || name.contains('cardiovascular')) {
    return Icons.favorite;
  }
  if (name.contains('airway') || name.contains('respir') || name.contains('oxygen')) {
    return Icons.air;
  }
  if (name.contains('bleed') || name.contains('blood') || name.contains('hemorrhage')) {
    return Icons.water_drop_outlined;
  }
  if (name.contains('iv') || name.contains('vascular') || name.contains('fluid')) {
    return Icons.vaccines_outlined;
  }
  if (name.contains('medication') || name.contains('drug')) {
    return Icons.medication_outlined;
  }
  return Icons.medical_services_outlined;
}
