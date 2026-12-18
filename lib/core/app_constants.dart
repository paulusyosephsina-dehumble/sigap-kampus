/// Konstanta tetap aplikasi SIGAP Kampus (V1).
class AppConstants {
  const AppConstants._();

  // Role pengguna
  static const String rolePelapor = 'pelapor';
  static const String rolePetugas = 'petugas';

  // Status laporan tetap
  static const String statusAll = 'Semua';
  static const String statusMenunggu = 'Menunggu';
  static const String statusDiproses = 'Diproses';
  static const String statusSelesai = 'Selesai';

  static const List<String> statuses = <String>[
    statusMenunggu,
    statusDiproses,
    statusSelesai,
  ];

  static const List<String> statusFilters = <String>[
    statusAll,
    statusMenunggu,
    statusDiproses,
    statusSelesai,
  ];

  // 6 kategori kerusakan tetap (V1)
  static const List<String> categories = <String>[
    'AC / Pendingin',
    'Proyektor / AV',
    'Listrik / Lampu',
    'Furnitur',
    'Plumbing / Air',
    'Lainnya',
  ];

  // Nama tabel dan bucket Supabase
  static const String profilesTable = 'profiles';
  static const String reportsTable = 'reports';
  static const String reportPhotosBucket = 'report-photos';
}
