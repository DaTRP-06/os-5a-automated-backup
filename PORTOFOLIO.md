# Portofolio Individu Proyek Akhir Sistem Operasi

## 1. Identitas Mahasiswa
* **Nama:** [Nama Lengkap Anda]
* **NIM:** 2510512005
* **Kelas / Kelompok:** Kelas PBI — Kelompok 1
* **Topik Proyek:** 5A — Sistem Otomasi Backup dan Pemulihan Data Linux
* **Peran:** Anggota 5 (Sinkronisasi/Concurrency Lock, Logging & Pelaporan, Benchmark CPU/Memori, & Isolasi Docker Read-Only)
* **Tautan Repository Utama:** https://github.com/DaTRP-06/os-5a-automated-backup
* **Commit Kontribusi Utama:** `8333e8c`, `daa9cb8`

## 2. Ringkasan Kontribusi Teknis
1. **Concurrency Lock (`flock`):** Mengimplementasikan mekanisme *mutual exclusion* menggunakan `flock -n` pada file lock (`/tmp/backup_5a.lock`) di `scripts/backup.sh` agar dua proses backup tidak berjalan bersamaan dan merusak arsip maupun log.
2. **Logging & Laporan Otomatis:** Membangun helper pencatatan log (`logs/backup.log`) serta generator ringkasan eksekusi (`output/laporan.txt`) yang memuat waktu eksekusi, direktori sumber/tujuan, nama arsip, dan nilai `sha256sum`.
3. **Integrasi Alur & Pengujian Beban Kerja:** Menghubungkan `validate.sh`, `backup.sh`, `verify.sh`, dan `restore.sh` menjadi alur terpadu, melakukan uji hak akses lintas user non-root (`backupops` vs `outsider`), serta mengukur penggunaan CPU dan memori pada dua ukuran dataset dummy (`10 MB` dan `150 MB`).
4. **Isolasi Docker Read-Only:** Menjalankan pengujian container ringan `alpine:3.20` dengan `--mount type=bind,...,readonly` terhadap direktori `output/` untuk memastikan layanan inspeksi laporan tidak dapat memodifikasi berkas host.

## 3. Bukti Skenario Uji Positif (+) & Negatif (-)
* **Skenario Positif (+):** Eksekusi backup tunggal menghasilkan arsip `.tar.gz`, checksum `.sha256`, dan `output/laporan.txt` (`exit 0`), serta container `alpine:3.20` berhasil membaca `/data/laporan.txt` (`exit 0`).
* **Skenario Negatif (-):** Eksekusi backup kedua saat lock `flock` aktif ditolak dengan `exit 6` (`evidence/scenario_tests.txt`), dan percobaan menulis ke `/data/laporan.txt` dari dalam container `alpine:3.20` ditolak dengan `Read-only file system` (`exit 1`) dengan hash `sha256sum` host tetap identik (`evidence/member5_docker_proof.txt`).

## 4. Analisis Konsep Sistem Operasi
* **Sinkronisasi & Critical Section:** Penggunaan `flock -n` menjamin *mutual exclusion* saat menulis arsip dan laporan tanpa risiko *deadlock* karena proses kedua langsung keluar dengan kode `6`.
* **Manajemen Proses, CPU, & Memori:** Berdasarkan pengukuran `/usr/bin/time -v` (`evidence/benchmark_cpu_mem.txt`), peningkatan data dari `10 MB` ke `150 MB` menaikkan waktu eksekusi dari `0.42s` ke `4.48s` (didominasi *system time* `3.72s` untuk I/O disk), sedangkan memori puncak (*Maximum RSS*) stabil di `8.76 MB – 8.85 MB` berkat pemrosesan *streaming*.
* **Proteksi & Isolasi Container:** Pembatasan *bind mount* `readonly` memanfaatkan *mount namespace* dan VFS kernel Linux agar container hanya memiliki izin baca.

## 5. Refleksi Pribadi
Melalui proyek ini saya memahami secara langsung bagaimana *file locking* (`flock`) mencegah *race condition* pada otomasi server serta bagaimana beban I/O disk memengaruhi *system time* dan *context switches*.
