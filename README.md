# Sistem Otomasi Backup & Pemulihan Data Linux (Topik 5A)

**Mata Kuliah:** Sistem Operasi & Praktikum Sistem Operasi (Semester Ganjil 2026/2027)  
**Kelas / Kelompok:** Kelas PBI — Kelompok 1 (S1 Sistem Informasi, FIK UPN "Veteran" Jakarta)  
**Dosen Pengampu:** Rido Zulfahmi, S.Kom., M.TI.  
**Lingkungan Uji:** Ubuntu Desktop 24.04 LTS (2 vCPU, 4 GB RAM)

## 1. Struktur Repository

    os-5a-automated-backup/
    ├── config/backup.conf              # Konfigurasi direktori, permission, & exit code (0–6)
    ├── docs/                           # Laporan utama teori SO (12–18 halaman)
    ├── evidence/
    │   ├── benchmark_cpu_mem.txt       # Bukti beban uji CPU & memori (10 MB vs 150 MB)
    │   ├── member5_docker_proof.txt    # Bukti isolasi Docker bind mount read-only (alpine:3.20)
    │   ├── permission_test.txt         # Bukti uji user non-root (backupops vs outsider)
    │   └── scenario_tests.txt          # Bukti skenario positif/negatif seluruh anggota (1–5)
    ├── logs/backup.log                 # Log operasional eksekusi skrip
    ├── output/laporan.txt              # Laporan ringkasan hasil backup (dimount read-only ke Docker)
    ├── scripts/
    │   ├── validate.sh                 # Anggota 1: Validasi parameter CLI & direktori sumber
    │   ├── backup.sh                   # Anggota 2 & 5: Lock flock, arsip .tar.gz, permission, checksum, & laporan
    │   ├── verify.sh                   # Anggota 3: Pembuatan & verifikasi integritas sha256sum
    │   └── restore.sh                  # Anggota 4: Verifikasi integritas & ekstraksi pemulihan data
    ├── tests/                          # Dataset uji dummy
    ├── PORTOFOLIO.md                   # Portofolio individu pemilik repository utama (Anggota 5)
    └── README.md

## 2. Daftar Kode Keluar (Exit Codes)

| Exit Code | Konstanta | Modul & Penanggung Jawab | Keterangan |
| :---: | :--- | :--- | :--- |
| `0` | `EXIT_OK` | Semua Modul | Proses berhasil dijalankan |
| `1` | `EXIT_ERR_GENERAL` | Docker / Umum | Error umum atau penolakan tulis pada bind mount read-only |
| `2` | `EXIT_ERR_SOURCE` | `scripts/validate.sh` (Anggota 1) | Argumen tidak valid, direktori sumber kosong/tidak ditemukan |
| `3` | `EXIT_ERR_ARCHIVE` | `config/backup.conf` & `backup.sh` (Anggota 2) | Direktori tujuan read-only / gagal membuat arsip `.tar.gz` |
| `4` | `EXIT_ERR_VERIFY` | `scripts/verify.sh` (Anggota 3) | File arsip/checksum hilang atau terjadi *checksum mismatch* |
| `5` | `EXIT_ERR_RESTORE` | `scripts/restore.sh` (Anggota 4) | Pemulihan ditolak karena arsip korup atau gagal verifikasi |
| `6` | `EXIT_ERR_LOCK` | `scripts/backup.sh` (Anggota 5) | Eksekusi ganda dicegah oleh kunci `flock` (*Critical Section*) |

## 3. Petunjuk Instalasi & Pengujian

* **Persiapan Awal:**
  `git clone https://github.com/DaTRP-06/os-5a-automated-backup.git && cd os-5a-automated-backup && chmod +x scripts/*.sh`
* **Menjalankan Backup Terintegrasi (`validate.sh` -> `backup.sh` -> `verify.sh`):**
  `mkdir -p /tmp/demo_src /tmp/demo_dest && echo "contoh data" > /tmp/demo_src/dokumen.txt && bash scripts/backup.sh /tmp/demo_src /tmp/demo_dest`
* **Uji Lock Ganda (`exit 6`):**
  `TEST_SLEEP=2 bash scripts/backup.sh /tmp/demo_src /tmp/demo_dest & sleep 0.3 && bash scripts/backup.sh /tmp/demo_src /tmp/demo_dest`
* **Uji Verifikasi (`exit 0`/`4`) & Pemulihan (`exit 0`/`5`):**
  `ARCHIVE=$(ls -t /tmp/demo_dest/*.tar.gz | head -n 1) && bash scripts/verify.sh "$ARCHIVE" && bash scripts/restore.sh "$ARCHIVE" /tmp/demo_restore`
* **Uji Isolasi Docker Read-Only (`alpine:3.20`):**
  `docker run --rm --mount type=bind,src="$(pwd)/output",dst=/data,readonly alpine:3.20 cat /data/laporan.txt`

## 4. Pembagian Tugas Anggota (Kelompok 1 — Kelas PBI)

1. **Rafael Christian Pramuditya (2510512056)** — Validasi parameter CLI & direktori sumber (`scripts/validate.sh`)
2. **Naila Izzatul Kamilah (2510512101)** — Pengarsipan `.tar.gz` bertimestamp & proteksi direktori (`config/backup.conf`, `scripts/backup.sh`)
3. **Yohanes Steven Hasiolan (2510512087)** — Pembuatan & verifikasi integritas SHA-256 (`scripts/verify.sh`)
4. **Tiffana Ryadinka Zylastia (2510512107)** — Pemulihan data terverifikasi (`scripts/restore.sh`)
5. **Ardaffa Ihsan Sulus (2510512005 / `@DaTRP-06`)** — Concurrency lock (`flock`), logging, laporan otomatis, benchmark CPU/memori, & isolasi Docker read-only
