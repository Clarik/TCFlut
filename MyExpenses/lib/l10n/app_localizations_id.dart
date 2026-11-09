// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Indonesian (`id`).
class AppLocalizationsId extends AppLocalizations {
  AppLocalizationsId([String locale = 'id']) : super(locale);

  @override
  String get settingsTitle => 'Pengaturan';

  @override
  String get settingsLanguage => 'Bahasa';

  @override
  String get settingsAmounts => 'Nominal';

  @override
  String get settingsShowCents => 'Tampilkan sen';

  @override
  String get settingsShowCentsHint =>
      'Jika mati, nominal dibulatkan ke bawah ke angka bulat.';

  @override
  String get settingsData => 'Data Anda';

  @override
  String get settingsTheme => 'Tema';

  @override
  String get themeSystem => 'Ikuti perangkat';

  @override
  String get themeLight => 'Terang';

  @override
  String get themeDark => 'Gelap';

  @override
  String get themeOcean => 'Samudra';

  @override
  String get themeOceanHint => 'Terang, dengan warna biru lembut';

  @override
  String get close => 'Tutup';

  @override
  String get cancel => 'Batal';

  @override
  String get retry => 'Coba lagi';

  @override
  String get tryAgain => 'Coba lagi';

  @override
  String get save => 'Simpan';

  @override
  String get saving => 'Menyimpan…';

  @override
  String get discard => 'Buang';

  @override
  String get add => 'Tambah';

  @override
  String get signOut => 'Keluar';

  @override
  String get signInSubtitle => 'Masuk untuk melihat catatan Anda.';

  @override
  String get emailLabel => 'Email';

  @override
  String get passwordLabel => 'Kata sandi';

  @override
  String get showPassword => 'Tampilkan kata sandi';

  @override
  String get hidePassword => 'Sembunyikan kata sandi';

  @override
  String get signInButton => 'Masuk';

  @override
  String get signInMissingFields => 'Masukkan email dan kata sandi Anda.';

  @override
  String get signInWrongLogin => 'Email atau kata sandi salah.';

  @override
  String get signInFailed => 'Gagal masuk. Coba lagi.';

  @override
  String get testLoginsTitle => 'Mode lokal. Ketuk salah satu login uji:';

  @override
  String testLogin(String role, String email) {
    return '$role: $email';
  }

  @override
  String get roleOwner => 'Pemilik';

  @override
  String get roleNoAccess => 'Bukan pemilik';

  @override
  String get noAccessTitle => 'Tidak ada akses';

  @override
  String noAccessBody(String email) {
    return 'Anda masuk sebagai $email. Hanya pemilik aplikasi ini yang bisa melihat catatannya.';
  }

  @override
  String get problemForbidden => 'Anda tidak punya akses untuk melakukan ini.';

  @override
  String get problemInvalidInput =>
      'Server tidak menerima data ini. Periksa isinya, lalu coba lagi.';

  @override
  String get problemNoReply =>
      'Tidak ada balasan dari server. Periksa koneksi, lalu coba lagi.';

  @override
  String get problemUnexpected => 'Terjadi kesalahan. Coba lagi.';

  @override
  String get noPeople =>
      'Belum ada orang. Pakai Tambah orang untuk mencatat uang dengan seseorang.';

  @override
  String get noEntries => 'Belum ada transaksi.';

  @override
  String get addPerson => 'Tambah orang';

  @override
  String get addPersonHint =>
      'Orang yang Anda kirimi uang atau yang mengirimi Anda uang, misalnya Ibu.';

  @override
  String get personNameLabel => 'Nama';

  @override
  String get addPersonRetryNote =>
      'Coba lagi mengirim permintaan yang sama. Orang ini hanya ditambahkan sekali.';

  @override
  String get testToolsTooltip => 'Alat uji lokal';

  @override
  String get testToolLoseReply => 'Uji: hilangkan balasan berikutnya';

  @override
  String get testToolReset => 'Uji: atur ulang data contoh';

  @override
  String get testLoseReplyDone =>
      'Simpanan berikutnya tetap tersimpan, tetapi aplikasi tidak mendapat balasan. Lalu pakai Coba lagi.';

  @override
  String get testResetTitle => 'Atur ulang data contoh?';

  @override
  String get testResetBody =>
      'Ini menghapus semua orang, transaksi, dan kategori lokal di perangkat ini, lalu mengembalikan data contoh.';

  @override
  String get testResetConfirm => 'Atur ulang';

  @override
  String get testResetDone => 'Data contoh sudah dikembalikan.';

  @override
  String get fullHistory => 'Riwayat lengkap';

  @override
  String get settle => 'Lunasi';

  @override
  String get settleTooltip => 'Catat pembayaran agar saldo menjadi 0';

  @override
  String settleDoneTheyPaid(String name, String amount) {
    return 'Dicatat: $name mengirim $amount kepada Anda. Lunas.';
  }

  @override
  String settleDoneYouPaid(String name, String amount) {
    return 'Dicatat: Anda mengirim $amount kepada $name. Lunas.';
  }

  @override
  String get settleUndone => 'Pelunasan dibatalkan.';

  @override
  String get balanceTitle => 'Saldo';

  @override
  String get balanceSettled => 'Lunas';

  @override
  String balanceTheyOweYou(String name, String amount) {
    return '$name berutang $amount kepada Anda';
  }

  @override
  String balanceYouOweThem(String name, String amount) {
    return 'Anda berutang $amount kepada $name';
  }

  @override
  String kindSentChoice(String name) {
    return 'Saya kirim ke $name';
  }

  @override
  String kindReceivedChoice(String name) {
    return '$name kirim ke saya';
  }

  @override
  String entrySentTitle(String name) {
    return 'Anda kirim ke $name';
  }

  @override
  String entryReceivedTitle(String name) {
    return '$name kirim ke Anda';
  }

  @override
  String effectSent(String name) {
    return 'Ini menambah utang $name kepada Anda, atau mengurangi utang Anda kepada $name.';
  }

  @override
  String effectReceived(String name) {
    return 'Ini mengurangi utang $name kepada Anda, atau menambah utang Anda kepada $name.';
  }

  @override
  String get newEntryTitle => 'Transaksi baru';

  @override
  String get editEntryTitle => 'Ubah transaksi';

  @override
  String get amountLabel => 'Jumlah';

  @override
  String get amountHelper => 'Bilangan bulat, atau dengan sen seperti 12,50';

  @override
  String amountPreview(String amount) {
    return 'Anda memasukkan $amount';
  }

  @override
  String get amountInvalid =>
      'Masukkan jumlah di atas nol, seperti 1500 atau 12,50.';

  @override
  String get dateOptional => 'Tanggal (opsional)';

  @override
  String get dateNotRecorded => 'Tanggal tidak dicatat';

  @override
  String get setDate => 'Pilih tanggal';

  @override
  String get changeDate => 'Ubah';

  @override
  String get clearDate => 'Hapus tanggal';

  @override
  String get noteOptional => 'Catatan (opsional)';

  @override
  String get entryRetryNote =>
      'Coba lagi mengirim transaksi yang sama. Transaksi hanya dihitung sekali.';

  @override
  String get categoryLabel => 'Kategori';

  @override
  String get noCategory => 'Tanpa kategori';

  @override
  String get deletedCategory => 'Kategori dihapus';

  @override
  String get newCategory => 'Kategori baru';

  @override
  String get newCategoryHint =>
      'Misalnya Belanja, Tagihan, atau Bayar kembali.';

  @override
  String get categoryNameLabel => 'Nama';

  @override
  String get categoriesTitle => 'Kategori';

  @override
  String get categoriesHint =>
      'Satu daftar untuk semua orang. Yang terakhir dipakai ada di atas.';

  @override
  String get noCategories =>
      'Belum ada kategori. Pakai Kategori baru untuk menambahkannya.';

  @override
  String get deleteCategoryTooltip => 'Hapus kategori';

  @override
  String deleteCategoryTitle(String name) {
    return 'Hapus $name?';
  }

  @override
  String get deleteCategoryBody =>
      'Transaksi dengan kategori ini akan menampilkan Kategori dihapus. Jika Anda menambahkan nama yang sama lagi, kategori itu tampil lagi.';

  @override
  String get deleteCategoryConfirm => 'Hapus';

  @override
  String get categoryDeleted => 'Kategori dihapus.';

  @override
  String historyTitle(String name) {
    return 'Riwayat · $name';
  }

  @override
  String get historyShow => 'Tampilkan';

  @override
  String get allMonths => 'Semua bulan';

  @override
  String get byCategory => 'Per kategori';

  @override
  String youSentAmount(String amount) {
    return 'Anda kirim $amount';
  }

  @override
  String theySentAmount(String name, String amount) {
    return '$name kirim $amount';
  }

  @override
  String get noTotals => 'Tidak ada transaksi pada periode ini.';

  @override
  String get entries => 'Transaksi';

  @override
  String entriesInMonth(String month) {
    return 'Transaksi pada $month';
  }

  @override
  String get noDatedEntries => 'Tidak ada transaksi bertanggal.';

  @override
  String get everyEntryHasDate => 'Semua transaksi punya tanggal.';

  @override
  String get sortTooltip => 'Urutkan';

  @override
  String get sortNewestDate => 'Tanggal terbaru dulu';

  @override
  String get sortOldestDate => 'Tanggal terlama dulu';

  @override
  String get sortRecentlyAdded => 'Terakhir ditambahkan dulu';

  @override
  String get dateRange => 'Rentang tanggal…';

  @override
  String entriesInRange(String from, String to) {
    return 'Transaksi dari $from sampai $to';
  }

  @override
  String get moreActions => 'Lainnya';

  @override
  String get editThisEntry => 'Ubah transaksi ini';

  @override
  String get removeThisEntry => 'Hapus transaksi ini';

  @override
  String get removeDialogTitle => 'Hapus transaksi ini?';

  @override
  String get removeDialogBody =>
      'Transaksi ini keluar dari riwayat dan saldo. Selama 24 jam Anda bisa mengembalikannya dari Baru dihapus di Pengaturan. Setelah itu transaksi dihapus permanen.';

  @override
  String get removeDialogConfirm => 'Hapus';

  @override
  String get removeDone =>
      'Transaksi dihapus. Anda bisa memulihkannya selama 24 jam.';

  @override
  String get undo => 'Urungkan';

  @override
  String get recentlyDeleted => 'Baru dihapus';

  @override
  String get recentlyDeletedHint =>
      'Orang dan transaksi yang dihapus disimpan di sini selama 24 jam. Setelah itu dihapus permanen.';

  @override
  String get noDeletedEntries =>
      'Tidak ada transaksi yang dihapus dalam 24 jam terakhir.';

  @override
  String get restore => 'Pulihkan';

  @override
  String get restoreDone => 'Transaksi dipulihkan.';

  @override
  String deletedHoursLeft(int hours) {
    return 'Sisa $hours jam';
  }

  @override
  String get deletedUnderAnHour => 'Sisa kurang dari 1 jam';

  @override
  String balanceOwesYouShort(String amount) {
    return 'Berutang $amount kepada Anda';
  }

  @override
  String balanceYouOweShort(String amount) {
    return 'Anda berutang $amount';
  }

  @override
  String get editPersonName => 'Ubah nama';

  @override
  String get removePerson => 'Hapus orang';

  @override
  String removePersonTitle(String name) {
    return 'Hapus $name?';
  }

  @override
  String removePersonBody(String name) {
    return '$name dan semua transaksi dengan $name dipindahkan ke Baru dihapus. Anda bisa memulihkannya di sana selama 24 jam.';
  }

  @override
  String removePersonNotSettled(String balance) {
    return 'Belum lunas: $balance.';
  }

  @override
  String get removePersonConfirm => 'Hapus';

  @override
  String personRemoved(String name) {
    return '$name dihapus.';
  }

  @override
  String personRestored(String name) {
    return '$name dipulihkan, dengan semua transaksinya.';
  }

  @override
  String get personGone => 'Orang ini sudah tidak ada di daftar.';

  @override
  String get deletedPeople => 'Orang';

  @override
  String deletedPersonEntries(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count transaksi',
      zero: 'Tidak ada transaksi',
    );
    return '$_temp0';
  }

  @override
  String get renameCategory => 'Ganti nama kategori';

  @override
  String get renameCategoryTooltip => 'Ganti nama';

  @override
  String get renameCategoryHint =>
      'Semua transaksi dengan kategori ini ikut memakai nama baru.';

  @override
  String categoryNameTaken(String name) {
    return 'Sudah ada kategori bernama $name.';
  }

  @override
  String get categoryRenamed => 'Nama kategori diubah.';
}
