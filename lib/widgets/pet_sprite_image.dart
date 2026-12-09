import 'dart:io';
import 'package:flutter/material.dart';
import '../data/pets.dart';

class PetSpriteImage extends StatelessWidget {
  final PetModel pet;
  final double size;
  final bool blinking;
  final bool walkFrame;

  const PetSpriteImage({
    super.key,
    required this.pet,
    required this.size,
    this.blinking = false,
    this.walkFrame = false,
  });

  @override
  Widget build(BuildContext context) {
    if (pet.isCustom && pet.customFilePath != null) {
      return Image.file(
        File(pet.customFilePath!),
        width: size,
        height: size,
        fit: BoxFit.contain,
        filterQuality: FilterQuality.medium,
        errorBuilder: (_, _, _) => Icon(
          Icons.pets_rounded,
          size: size * 0.6,
          color: pet.accent,
        ),
      );
    }

    String path = pet.assetPath;
    if (walkFrame && pet.walkAssetPath != null) {
      path = pet.walkAssetPath!;
    } else if (blinking && pet.blinkAssetPath != null) {
      path = pet.blinkAssetPath!;
    }

    return Image.asset(
      path,
      width: size,
      height: size,
      fit: BoxFit.contain,
      gaplessPlayback: true,
      filterQuality: FilterQuality.medium,
    );
  }
}
