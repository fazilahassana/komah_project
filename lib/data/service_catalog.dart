// [DATA] Pilihan tetap untuk dropdown dan tarif. Statis (tanpa backend).
import 'package:flutter/material.dart';

class Canteen {
  const Canteen(this.name, this.location);
  final String name;
  final String location;
}

class MenuItem {
  const MenuItem(this.name, this.price);
  final String name;
  final int price; // perkiraan talangan, bayar riil via struk
}

class ItemCategory {
  const ItemCategory(this.name, this.note);
  final String name;
  final String note;
}

class ServiceCatalog {
  ServiceCatalog._();

  static const canteens = [
    Canteen('Kantin FTI UNAND (Bu Yus)', 'Samping Gazebo Bawah'),
    Canteen('Kantin Gedung C UNAND', 'Lantai dasar Gedung C'),
    Canteen('Kopi Toga & Roti', 'Samping Gazebo FMIPA'),
  ];

  static const menus = [
    MenuItem('Paket Ayam Geprek + Es Teh', 18000),
    MenuItem('Nasi Goreng + Teh Manis', 15000),
    MenuItem('Kopi Susu + Roti Bakar', 10000),
  ];

  static const categories = [
    ItemCategory('Dokumen & Buku Kuliah', 'Maks. 5 kg (aman di motor)'),
    ItemCategory('Paket & Belanjaan', 'Maks. 5 kg (aman di motor)'),
    ItemCategory('Alat Tulis & Praktikum', 'Maks. 5 kg (aman di motor)'),
  ];

  // Ongkos tetap per layanan (estimasi tarif asli milik modul lain).
    // Rincian tarif tetap (angka contoh sesuai desain, bukan hitungan jarak).
  static const int serviceFee = 2000;
  static const int weightFee = 3000;
  static const int discount = 2000;
  static const double maxWeightKg = 5;
  static const int maxPassengers = 1;

  // Ongkos antar sama untuk semua layanan.
  static int baseFare(String service) => 8000;

  static MenuItem? menuByName(String? name) {
    for (final m in menus) {
      if (m.name == name) return m;
    }
    return null;
  }
}

IconData serviceIcon(String service) {
  switch (service) {
    case 'Antar Makanan':
      return Icons.ramen_dining;
    case 'Antar Barang':
      return Icons.inventory_2_outlined;
    default:
      return Icons.two_wheeler;
  }
}

String serviceDescription(String service) {
  switch (service) {
    case 'Antar Makanan':
      return 'Makan enak tanpa antre.';
    case 'Antar Barang':
      return 'Titipan kamu, kami antar.';
    default:
      return 'Ke kelas? Yuk, berangkat.';
  }
}

// Format rupiah: 18000 -> "Rp 18.000"
String rupiah(int value) {
  final s = value.abs().toString();
  final buf = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) buf.write('.');
    buf.write(s[i]);
  }
  return '${value < 0 ? '-' : ''}Rp $buf';
  
}