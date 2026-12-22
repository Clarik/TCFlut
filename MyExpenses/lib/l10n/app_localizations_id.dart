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
      'Jika mati, nominal dibulatkan ke bawah ke angka bulat';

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
  String get done => 'Selesai';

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
  String get discardEntryQuestion => 'Buang transaksi ini?';

  @override
  String get discardChangesQuestion => 'Buang perubahan Anda?';

  @override
  String get discardNote => 'Yang sudah Anda ketik akan hilang.';

  @override
  String get keepEditing => 'Lanjut mengisi';

  @override
  String get add => 'Tambah';

  @override
  String get signOut => 'Keluar';

  @override
  String get settingsAccount => 'Akun';

  @override
  String get signOutQuestion => 'Keluar?';

  @override
  String get signOutNote =>
      'Catatan Anda tetap tersimpan. Masuk lagi untuk melihatnya.';

  @override
  String get signInSubtitle => 'Masuk untuk melihat catatan Anda';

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
  String get signInSessionEnded => 'Anda telah keluar. Silakan masuk lagi.';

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
  String get problemStorageFull =>
      'Perangkat ini tidak dapat menyimpan perubahan. Penyimpanan untuk aplikasi ini mungkin penuh.';

  @override
  String get welcomeTitle => 'Belum ada orang di buku Anda';

  @override
  String get welcomeBody =>
      'MyExpenses mencatat saldo dengan setiap orang yang Anda pinjami atau pinjam uangnya.';

  @override
  String get welcomeStep1 => 'Tambahkan orang';

  @override
  String get welcomeStep2 => 'Catat uang yang Anda kirim dan yang mereka kirim';

  @override
  String get welcomeStep3 =>
      'Saat utang dibayar, Lunasi mencatatnya dengan satu ketukan';

  @override
  String get welcomeAction => 'Tambah orang pertama';

  @override
  String get noEntries => 'Belum ada transaksi.';

  @override
  String get addPerson => 'Tambah orang';

  @override
  String get addPersonHint =>
      'Orang yang Anda kirimi uang atau yang mengirimi Anda uang, misalnya Ibu';

  @override
  String get personNameLabel => 'Nama';

  @override
  String get nameRequired => 'Masukkan nama.';

  @override
  String get rangeTitle => 'Pilih tanggal';

  @override
  String get rangeTapLastDay => 'Sekarang ketuk hari terakhir';

  @override
  String get rangeChooseMonth => 'Pilih bulan';

  @override
  String get rangeChooseYear => 'Pilih tahun';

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
  String get testToolEmpty => 'Mulai kosong: hapus semua data';

  @override
  String get testEmptyTitle => 'Mulai tanpa data?';

  @override
  String get testEmptyBody =>
      'Ini menghapus semua orang, transaksi, dan kategori di perangkat ini, dan mengosongkan Baru dihapus. Tidak ada yang dikembalikan. Pengaturan Anda tetap.';

  @override
  String get testEmptyConfirm => 'Hapus semua';

  @override
  String get testEmptyDone =>
      'Semua data dihapus. Tambahkan orang untuk mulai.';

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
  String settleTooLarge(String amount) {
    return 'Saldo ini terlalu besar untuk dilunasi dalam satu transaksi. Transaksi terbesar adalah $amount. Catat pembayarannya dalam beberapa bagian.';
  }

  @override
  String get settledTag => 'Lunas';

  @override
  String get settledTagTooltip => 'Dicatat dengan Lunasi';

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
  String get amountHelper => 'Contoh 50000, 12,50, 50rb atau 1,5jt';

  @override
  String get addThreeZeros => 'Tambah tiga nol';

  @override
  String amountPreview(String amount) {
    return 'Anda memasukkan $amount';
  }

  @override
  String get amountInvalid =>
      'Masukkan jumlah di atas nol, seperti 1500 atau 12,50.';

  @override
  String get dateLabel => 'Tanggal';

  @override
  String get dateToday => 'Hari ini';

  @override
  String get dateYesterday => 'Kemarin';

  @override
  String get dateOther => 'Tanggal lain';

  @override
  String get dateNone => 'Tanpa tanggal';

  @override
  String get ok => 'OK';

  @override
  String get dateNotRecorded => 'Tanggal tidak dicatat';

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
  String get newCategoryHint => 'Misalnya Belanja, Tagihan, atau Bayar kembali';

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
  String showAllCategories(int count) {
    return 'Tampilkan semua $count kategori';
  }

  @override
  String get showFewerCategories => 'Tampilkan lebih sedikit';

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
  String get sortTooltip => 'Urutkan dan pilih kategori';

  @override
  String get sortNewestDate => 'Tanggal terbaru dulu';

  @override
  String get sortOldestDate => 'Tanggal terlama dulu';

  @override
  String get chooseCategories => 'Pilih kategori…';

  @override
  String get chooseCategoriesTitle => 'Pilih kategori';

  @override
  String get noFilterOn =>
      'Tidak ada filter yang aktif. Semua transaksi ditampilkan. Ketuk kategori untuk memfilter.';

  @override
  String get noEntriesInCategories =>
      'Tidak ada transaksi di kategori yang dipilih.';

  @override
  String get reorderTip =>
      'Tahan transaksi untuk memindahkannya di hari yang sama';

  @override
  String get backToTop => 'Kembali ke atas';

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
  String get editSaved => 'Perubahan disimpan.';

  @override
  String get editUndone => 'Perubahan dibatalkan.';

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

  @override
  String get totalsOwedToYou => 'Orang berutang kepada Anda';

  @override
  String get totalsYouOwe => 'Anda berutang';

  @override
  String get reportsTitle => 'Laporan';

  @override
  String get openReports => 'Laporan dan grafik';

  @override
  String get searchTitle => 'Cari';

  @override
  String get searchEntries => 'Cari transaksi';

  @override
  String searchEntriesOf(String name) {
    return 'Cari transaksi $name';
  }

  @override
  String get searchHint => 'Catatan, kategori, orang, atau jumlah';

  @override
  String get searchClearText => 'Hapus teks';

  @override
  String get filterEveryone => 'Semua orang';

  @override
  String get filterAnyCategory => 'Semua kategori';

  @override
  String get filterBothWays => 'Kirim dan terima';

  @override
  String get filterSentOnly => 'Anda kirim';

  @override
  String get filterReceivedOnly => 'Anda terima';

  @override
  String get filterAnyDate => 'Semua tanggal';

  @override
  String get filterClearDate => 'Hapus tanggal';

  @override
  String get filterClearAll => 'Hapus filter';

  @override
  String get filterKindLabel => 'Arah';

  @override
  String get filterDateLabel => 'Tanggal';

  @override
  String searchCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count transaksi',
      zero: 'Tidak ada transaksi',
    );
    return '$_temp0';
  }

  @override
  String receivedAmount(String amount) {
    return 'Anda terima $amount';
  }

  @override
  String get searchNoResults => 'Tidak ada transaksi yang cocok.';

  @override
  String get personLabel => 'Orang';

  @override
  String get personRequired => 'Pilih orang.';

  @override
  String get newPerson => 'Orang baru';

  @override
  String get kindSentGeneric => 'Saya kirim';

  @override
  String get kindReceivedGeneric => 'Mereka kirim ke saya';

  @override
  String get choosePersonFirst => 'Pilih dengan siapa transaksi ini';

  @override
  String entrySaved(String title, String amount) {
    return 'Tersimpan: $title, $amount.';
  }

  @override
  String get periodLastSixMonths => '6 bulan terakhir';

  @override
  String get periodLastTwelveMonths => '12 bulan terakhir';

  @override
  String get periodThisYear => 'Tahun ini';

  @override
  String get periodLastYear => 'Tahun lalu';

  @override
  String get periodAllTime => 'Semua waktu';

  @override
  String reportUndatedLeftOut(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count transaksi tanpa tanggal tidak dihitung.',
    );
    return '$_temp0';
  }

  @override
  String reportUndatedNotCharted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count transaksi tanpa tanggal masuk ke total, tetapi tidak ada di grafik bulan dan saldo.',
    );
    return '$_temp0';
  }

  @override
  String get chartByMonth => 'Kirim dan terima per bulan';

  @override
  String get chartByPerson => 'Per orang';

  @override
  String get chartBalance => 'Saldo dari waktu ke waktu';

  @override
  String get chartNetBalance => 'Saldo bersih dari waktu ke waktu';

  @override
  String get chartNetBalanceHint =>
      'Utang orang kepada Anda dikurangi utang Anda';

  @override
  String get chartNoData => 'Tidak ada transaksi pada periode ini.';

  @override
  String get chartTapBars => 'Ketuk bulan untuk melihat jumlahnya';

  @override
  String get chartTapLine => 'Ketuk grafik untuk melihat saldo pada hari itu';

  @override
  String netOwedToYou(String amount) {
    return 'Bersih: orang berutang $amount kepada Anda';
  }

  @override
  String netYouOwe(String amount) {
    return 'Bersih: Anda berutang $amount';
  }

  @override
  String get netSettled => 'Bersih: lunas';

  @override
  String get googleSheetTitle => 'Google Sheet';

  @override
  String get googleSheetIntro =>
      'Aplikasi menyalin setiap perubahan ke Google Sheet milik Anda, dan bisa memuat data dari sana di perangkat baru. Sheet hanya salinan: perubahan yang Anda buat di sana tertimpa saat sinkronisasi berikutnya, kecuali Anda memakai Pulihkan dari Sheet dulu. Siapa pun yang punya tautan dan kuncinya bisa membaca dan mengubah data Anda, jadi rahasiakan keduanya.';

  @override
  String get googleSheetLinkLabel => 'Tautan Apps Script';

  @override
  String get googleSheetLinkHint =>
      'Seperti https://script.google.com/macros/s/…/exec';

  @override
  String get googleSheetLinkInvalid =>
      'Tautan harus diawali https://script.google.com/ dan diakhiri /exec.';

  @override
  String get googleSheetKeyLabel => 'Kunci rahasia';

  @override
  String get googleSheetKeyRequired => 'Masukkan kunci rahasia.';

  @override
  String get googleSheetSaveLink => 'Simpan tautan';

  @override
  String get googleSheetRemove => 'Hapus tautan';

  @override
  String get googleSheetRemoved => 'Tautan dihapus.';

  @override
  String get googleSheetStatusNone => 'Belum ada tautan.';

  @override
  String get googleSheetStatusSaved => 'Tautan tersimpan. Belum terhubung.';

  @override
  String get googleSheetSyncNow => 'Sinkronkan sekarang';

  @override
  String get googleSheetRestore => 'Pulihkan dari Sheet';

  @override
  String get syncStatusRunning => 'Menyinkronkan…';

  @override
  String syncStatusDone(String time) {
    return 'Semua perubahan sudah ada di Sheet. Terakhir diperiksa: $time.';
  }

  @override
  String syncStatusWaiting(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count perubahan menunggu dikirim.',
    );
    return '$_temp0';
  }

  @override
  String get syncStatusConflict =>
      'Sheet diubah di perangkat lain. Ketuk Sinkronkan sekarang untuk memilih data yang disimpan.';

  @override
  String get syncProblemNoReply =>
      'Tidak ada jawaban dari Sheet. Periksa koneksi internet, dan pastikan akses skrip diatur ke Siapa saja (Anyone).';

  @override
  String get syncProblemBadKey =>
      'Kunci rahasia tidak cocok dengan kunci di skrip. Perbaiki, lalu simpan tautannya lagi.';

  @override
  String get syncProblemBusy =>
      'Sinkronisasi lain sedang berjalan. Coba lagi sebentar lagi.';

  @override
  String get syncProblemSetup =>
      'Tautan ini tidak menuju ke skrip MyExpenses yang sudah siap. Ulangi langkah penyiapan skrip.';

  @override
  String get syncProblemIncomplete =>
      'Penyimpanan terakhir ke Sheet terhenti di tengah jalan. Sinkronkan dulu dari perangkat yang punya data Anda.';

  @override
  String get syncProblemEmptySheet =>
      'Sheet kosong, jadi tidak ada yang bisa dipulihkan.';

  @override
  String get syncProblemOldScript =>
      'Skrip di Sheet Anda lebih lama dari aplikasi ini. Tempel Code.gs yang baru dan terapkan versi baru.';

  @override
  String get syncProblemNewerData =>
      'Sheet ditulis oleh versi aplikasi yang lebih baru. Perbarui aplikasi ini dulu.';

  @override
  String syncProblemBadValue(String tab, int row, String column) {
    return 'Tidak ada yang diubah. Nilai di tab $tab, baris $row, kolom $column tidak valid.';
  }

  @override
  String get syncProblemUnexpected => 'Sinkronisasi gagal. Coba lagi.';

  @override
  String syncCounts(int people, int entries) {
    String _temp0 = intl.Intl.pluralLogic(
      people,
      locale: localeName,
      other: '$people orang',
    );
    String _temp1 = intl.Intl.pluralLogic(
      entries,
      locale: localeName,
      other: '$entries transaksi',
    );
    return '$_temp0 dan $_temp1';
  }

  @override
  String get syncCopyTitle => 'Salin data perangkat ini ke Sheet?';

  @override
  String syncCopyBody(String counts) {
    return 'Sheet kosong. Perangkat ini punya $counts. Setelah ini, setiap perubahan disalin otomatis.';
  }

  @override
  String get syncCopyConfirm => 'Salin ke Sheet';

  @override
  String get syncChooseTitle => 'Data mana yang ingin Anda simpan?';

  @override
  String syncChooseBody(String sheet, String device) {
    return 'Sheet punya $sheet. Perangkat ini punya $device. Keduanya tidak digabung: data yang tidak Anda pilih akan diganti.';
  }

  @override
  String get syncChooseLoad => 'Muat dari Sheet';

  @override
  String get syncChooseReplace => 'Ganti isi Sheet';

  @override
  String get syncChooseLater => 'Nanti saja';

  @override
  String get syncReplaceTitle => 'Ganti isi Sheet?';

  @override
  String syncReplaceBody(String sheet, String device) {
    return '$sheet di Sheet diganti dengan $device dari perangkat ini.';
  }

  @override
  String get syncRestoreTitle => 'Pulihkan dari Sheet?';

  @override
  String syncRestoreBody(String device) {
    return 'Semua data di perangkat ini ($device) diganti dengan data dari Sheet.';
  }

  @override
  String get syncRestoreConfirm => 'Pulihkan';

  @override
  String syncRestored(String counts) {
    return 'Dimuat dari Sheet: $counts.';
  }

  @override
  String get syncDone => 'Semua perubahan sudah ada di Sheet.';

  @override
  String chartScaleTop(String amount) {
    return 'Puncak: $amount';
  }

  @override
  String get showSecretKey => 'Tampilkan kunci';

  @override
  String get hideSecretKey => 'Sembunyikan kunci';

  @override
  String personNameTaken(String name) {
    return 'Sudah ada orang bernama $name.';
  }

  @override
  String personRestoreNameTaken(String name) {
    return 'Sudah ada orang bernama $name. Ubah nama atau hapus orang itu dulu.';
  }

  @override
  String amountTooLarge(String amount) {
    return 'Jumlah terbesar adalah $amount.';
  }
}
