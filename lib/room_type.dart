import 'package:flutter/material.dart';

enum RoomPreference { single, double, family }

class RoomType {
  RoomType({
    required this.preference,
    required this.name,
    required this.icon,
    required this.amenities,
    required this.ratePerNight,
    this.isExpanded = false,
  });

  final RoomPreference preference;
  final String name;
  final IconData icon;
  final String amenities;
  final int ratePerNight;
  bool isExpanded;
}

List<RoomType> buildRooms(RoomPreference preferred) {
  return [
    RoomType(
      preference: RoomPreference.single,
      name: 'Single Room',
      icon: Icons.single_bed,
      amenities:
          'Single bed, bathroom, towel, kettle, shampoo, body wash, hairdryer, and complimentary Wi-Fi (RM 80/night).',
      ratePerNight: 80,
      isExpanded: preferred == RoomPreference.single,
    ),
    RoomType(
      preference: RoomPreference.double,
      name: 'Double Room',
      icon: Icons.bed,
      amenities:
          'Queen double bed, private balcony, bathroom, bath towels, electric kettle, shampoo, body wash, coffee set, and smart TV (RM 120/night).',
      ratePerNight: 120,
      isExpanded: preferred == RoomPreference.double,
    ),
    RoomType(
      preference: RoomPreference.family,
      name: 'Family Room',
      icon: Icons.family_restroom,
      amenities:
          'Two king beds, living lounge, bathtub, 4 bath towels, kettle, mini-fridge, shampoo, body wash, dental kits, and breakfast nook (RM 320/night).',
      ratePerNight: 320,
      isExpanded: preferred == RoomPreference.family,
    ),
  ];
}