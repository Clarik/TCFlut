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
  String get roleMember => 'Anggota';

  @override
  String get roleNoAccess => 'Tanpa akses';

  @override
  String get noAccessTitle => 'Tidak ada akses';

  @override
  String noAccessBody(String email) {
    return 'Anda masuk sebagai $email, tetapi login ini tidak punya akses ke catatan pengeluaran mana pun. Minta pemilik untuk memberi Anda akses.';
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
  String greeting(String name) {
    return 'Hai, $name';
  }

  @override
  String get personalAccountName => 'Pribadi';

  @override
  String get personalSpending => 'Pengeluaran pribadi';

  @override
  String get personalSpendingHint =>
      'Pengeluaran Anda dan tagihan yang dibayar orang lain untuk Anda';

  @override
  String get trackedAccounts => 'Akun yang dipantau';

  @override
  String get yourAccounts => 'Akun Anda';

  @override
  String get noTrackedAccounts =>
      'Belum ada akun yang dipantau. Pakai Tambah akun untuk memantau seseorang atau kelompok.';

  @override
  String get noAccounts => 'Belum ada akun.';

  @override
  String get recentEntries => 'Transaksi terbaru';

  @override
  String get noEntries => 'Belum ada transaksi.';

  @override
  String get addAccount => 'Tambah akun';

  @override
  String get addAccountHint =>
      'Seseorang atau kelompok yang ingin dipantau, misalnya Grup liburan.';

  @override
  String get accountNameLabel => 'Nama';

  @override
  String get addAccountRetryNote =>
      'Coba lagi mengirim permintaan yang sama. Akun hanya ditambahkan sekali.';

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
      'Ini menghapus semua akun dan transaksi lokal di perangkat ini, lalu mengembalikan data contoh.';

  @override
  String get testResetConfirm => 'Atur ulang';

  @override
  String get testResetDone => 'Data contoh sudah dikembalikan.';

  @override
  String get fullHistory => 'Riwayat lengkap';

  @override
  String get latestEntries => 'Transaksi terakhir';

  @override
  String get addEntry => 'Tambah transaksi';

  @override
  String get addSpending => 'Tambah belanja';

  @override
  String get addExpense => 'Tambah pengeluaran';

  @override
  String get settleUp => 'Lunasi';

  @override
  String get yourSpending => 'Pengeluaran Anda';

  @override
  String get yourSpendingHint =>
      'Pengeluaran Anda, ditambah tagihan yang dibayar orang lain untuk Anda.';

  @override
  String get balanceTitle => 'Saldo';

  @override
  String spendingLine(String amount) {
    return 'Pengeluaran: $amount';
  }

  @override
  String get balanceSettled => 'Lunas';

  @override
  String balanceTheyOweYou(String amount) {
    return 'Mereka berutang $amount kepada Anda';
  }

  @override
  String balanceYouOweThem(String amount) {
    return 'Anda berutang $amount kepada mereka';
  }

  @override
  String balanceYouOweOwner(String owner, String amount) {
    return 'Anda berutang $amount kepada $owner';
  }

  @override
  String balanceOwnerOwesYou(String owner, String amount) {
    return '$owner berutang $amount kepada Anda';
  }

  @override
  String get kindPaidForParty => 'Saya membayar untuk mereka';

  @override
  String get kindAdvanceToParty => 'Saya memberi uang muka';

  @override
  String get kindRepaymentReceived => 'Mereka membayar kembali';

  @override
  String get kindPartyPaidForMe => 'Mereka membayar untuk saya';

  @override
  String get kindRepaymentSent => 'Saya membayar kembali';

  @override
  String get kindSpentFromAdvance => 'Belanja dari uang muka';

  @override
  String get kindPersonalExpense => 'Pengeluaran pribadi';

  @override
  String get kindOpeningBalance => 'Saldo awal';

  @override
  String get kindLegacyEntry => 'Data lama';

  @override
  String get kindVoidEntry => 'Koreksi';

  @override
  String memberKindPaidForParty(String owner) {
    return '$owner membayar untuk Anda';
  }

  @override
  String memberKindAdvanceToParty(String owner) {
    return 'Uang muka dari $owner';
  }

  @override
  String memberKindRepaymentReceived(String owner) {
    return 'Anda membayar kembali ke $owner';
  }

  @override
  String memberKindPartyPaidForMe(String owner) {
    return 'Anda membayar untuk $owner';
  }

  @override
  String memberKindRepaymentSent(String owner) {
    return '$owner membayar kembali ke Anda';
  }

  @override
  String get effectPaidForParty =>
      'Anda membayar biaya untuk mereka. Utang mereka kepada Anda bertambah sebesar jumlah ini.';

  @override
  String get effectAdvanceToParty =>
      'Anda memberi mereka uang untuk dipakai nanti. Utang mereka kepada Anda bertambah sebesar jumlah ini.';

  @override
  String get effectRepaymentReceived =>
      'Mereka mengembalikan uang. Utang mereka kepada Anda berkurang sebesar jumlah ini. Uang ini bisa menutup beberapa biaya atau menyisakan kelebihan.';

  @override
  String get effectPartyPaidForMe =>
      'Mereka membayar tagihan untuk Anda. Utang mereka kepada Anda berkurang sebesar jumlah ini. Ini dihitung sebagai pengeluaran Anda sendiri.';

  @override
  String get effectRepaymentSent =>
      'Anda mengembalikan uang kepada mereka. Utang Anda kepada mereka berkurang sebesar jumlah ini.';

  @override
  String get effectSpentFromAdvance =>
      'Pembelian dengan uang muka yang Anda berikan. Saldo tidak berubah, karena uang muka sudah dihitung.';

  @override
  String get effectPersonalExpense =>
      'Pengeluaran Anda sendiri. Tidak mengubah saldo akun yang dipantau.';

  @override
  String get effectMemberSpentFromAdvance =>
      'Mencatat pembelian dengan uang yang Anda terima sebelumnya. Saldo tidak berubah.';

  @override
  String get fixEntryTitle => 'Perbaiki transaksi';

  @override
  String get fixEntryNote =>
      'Saat disimpan, transaksi lama dibatalkan dan transaksi ini disimpan. Transaksi lama tetap ada di riwayat dengan tanda dibatalkan.';

  @override
  String get whatHappened => 'Apa yang terjadi';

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
  String get categoryOptional => 'Kategori (opsional)';

  @override
  String get categoryHint => 'Makan, Perjalanan, Buku…';

  @override
  String get noteOptional => 'Catatan (opsional)';

  @override
  String get entryRetryNote =>
      'Coba lagi mengirim transaksi yang sama. Transaksi hanya dihitung sekali.';

  @override
  String historyTitle(String name) {
    return 'Riwayat · $name';
  }

  @override
  String get historyShow => 'Tampilkan';

  @override
  String get allMonths => 'Semua bulan';

  @override
  String get spendingByMonth => 'Pengeluaran per bulan';

  @override
  String get noSpending => 'Belum ada pengeluaran.';

  @override
  String get notInMonthlyTotals => 'Tidak masuk total bulanan';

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
  String get entryVoided => 'Dibatalkan';

  @override
  String get moreActions => 'Lainnya';

  @override
  String get fixThisEntry => 'Perbaiki transaksi ini';

  @override
  String get voidThisEntry => 'Batalkan transaksi ini';

  @override
  String get voidDialogTitle => 'Batalkan transaksi ini?';

  @override
  String get voidDialogBody =>
      'Transaksi tetap ada di riwayat dengan tanda dibatalkan, dan tidak dihitung dalam saldo dan pengeluaran. Setelah itu Anda bisa mencatat transaksi yang benar.';

  @override
  String get voidDialogCancel => 'Tidak';

  @override
  String get voidDialogConfirm => 'Ya, batalkan';

  @override
  String get voidDone => 'Transaksi dibatalkan.';

  @override
  String get removeThisEntry => 'Hapus transaksi ini';

  @override
  String get removeDialogTitle => 'Hapus transaksi ini?';

  @override
  String get removeDialogBody =>
      'Transaksi ini keluar dari riwayat, saldo, dan pengeluaran. Selama 24 jam Anda bisa mengembalikannya dari Baru dihapus di layar utama. Setelah itu transaksi dihapus permanen.';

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
      'Transaksi yang dihapus disimpan di sini selama 24 jam. Setelah itu transaksi dihapus permanen.';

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
}
