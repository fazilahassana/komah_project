const express = require('express');
const cors = require('cors');
const mysql = require('mysql2/promise');
const bcrypt = require('bcryptjs');
const {
  initFavoriteAddressesTable,
  registerFavoriteAddressRoutes,
} = require('./routes/favorite_addresses');
const {
  initOrderTrackingTables,
  registerOrderTrackingRoutes,
} = require('./routes/order_tracking');
const {
  initCampusSpotsTables,
  registerCampusSpotRoutes,
} = require('./routes/campus_spots');
const {
  initRatingKomplainTables,
  registerRatingKomplainRoutes,
} = require('./routes/rating_komplain');

// ── Konfigurasi MySQL: sesuaikan jika berbeda ──
const DB_CONFIG = {
  host: 'localhost',
  port: 3306,
  user: 'root',
  password: '', // XAMPP/Laragon bawaan: kosong
};
const DB_NAME = 'komah';

const app = express();
app.use(cors());
app.use(express.json({ limit: '10mb' })); // foto dikirim base64 di dalam JSON

let pool;

const SERVICES = ['Antar Orang', 'Antar Makanan', 'Antar Barang'];
const CANCELLABLE = ['waiting', 'driver_found', 'driver_on_the_way'];
const FLOW = ['waiting', 'driver_found', 'driver_on_the_way', 'in_progress', 'done'];
const MAX_WEIGHT = 5;

function toJson(r) {
  return {
    id: r.id,
    orderNumber: r.order_number,
    userId: r.user_id,
    service: r.service,
    pickup: r.pickup,
    destination: r.destination,
    passengers: r.passengers,
    note: r.note,
    canteen: r.canteen,
    menu: r.menu,
    foodEstimate: r.food_estimate,
    itemCategory: r.item_category,
    weightKg: r.weight_kg === null ? null : Number(r.weight_kg),
    photo: r.photo,
    status: r.status,
    cancelReason: r.cancel_reason,
    createdAt: r.created_at,
    updatedAt: r.updated_at,
  };
}

const str = (v) => (typeof v === 'string' ? v.trim() : '');

// [VALIDATION] Validasi di server, aturannya berbeda per layanan.
function validateOrder(b) {
  if (!SERVICES.includes(b.service)) return 'Layanan tidak dikenal.';
  const pickup = str(b.pickup);
  const destination = str(b.destination);
  const note = str(b.note);

  if (b.service === 'Antar Makanan') {
    if (!str(b.canteen)) return 'Kantin wajib dipilih.';
    if (!destination) return 'Lokasi pengantaran wajib diisi.';
    if (!str(b.menu)) return 'Menu wajib dipilih.';
    if (note.length > 500) return 'Catatan maksimal 500 karakter.';
    return null;
  }

  if (!pickup) return 'Lokasi jemput wajib diisi.';
  if (!destination) return 'Tujuan wajib diisi.';
  if (pickup.toLowerCase() === destination.toLowerCase()) {
    return 'Tujuan tidak boleh sama dengan lokasi jemput.';
  }

  if (b.service === 'Antar Orang') {
    const p = b.passengers === undefined || b.passengers === null ? 1 : Number(b.passengers);
    if (!Number.isInteger(p) || p < 1) return 'Jumlah penumpang tidak valid.';
    if (p > 1) return 'Hanya 1 penumpang untuk tiap motor, ya.';
    if (note.length > 100) return 'Catatan maksimal 100 karakter.';
  }

  if (b.service === 'Antar Barang') {
    if (!str(b.itemCategory)) return 'Jenis barang wajib dipilih.';
    // Berat divalidasi jika dikirim. Layar baru (R4) akan mewajibkannya.
    if (b.weightKg !== undefined && b.weightKg !== null) {
      const w = Number(b.weightKg);
      if (!(w > 0)) return 'Berat tidak valid.';
      if (w > MAX_WEIGHT) return 'Berat maksimal 5 kg, ya.';
    }
    if (note.length > 500) return 'Catatan maksimal 500 karakter.';
    if (b.photo && String(b.photo).length > 7_000_000) return 'Foto terlalu besar.';
  }
  return null;
}

// Nilai yang disimpan, disesuaikan dengan layanan (tidak boleh undefined).
function fields(b) {
  const food = b.service === 'Antar Makanan';
  const item = b.service === 'Antar Barang';
  const person = b.service === 'Antar Orang';
  const hasWeight = item && b.weightKg !== undefined && b.weightKg !== null;
  return {
    service: b.service,
    pickup: food ? str(b.canteen) : str(b.pickup),
    destination: str(b.destination),
    passengers: person ? Number(b.passengers ?? 1) : 1,
    note: str(b.note),
    canteen: food ? str(b.canteen) : null,
    menu: food ? str(b.menu) : null,
    foodEstimate: food ? Math.max(0, Number(b.foodEstimate) || 0) : 0,
    itemCategory: item ? str(b.itemCategory) : null,
    weightKg: hasWeight ? Number(b.weightKg) : null,
    photo: item && b.photo ? String(b.photo) : null,
  };
}

const wrap = (fn) => (req, res) =>
  fn(req, res).catch((err) => {
    console.error(err);
    res.status(500).json({ message: 'Terjadi kesalahan pada server.' });
  });

async function byId(id) {
  const [rows] = await pool.execute('SELECT * FROM orders WHERE id = ?', [id]);
  return rows[0] || null;
}

// ── POST /orders : buat pesanan (FR-01) ──
app.post('/orders', wrap(async (req, res) => {
  const error = validateOrder(req.body);
  if (error) return res.status(400).json({ message: error });

  const f = fields(req.body);
  const now = new Date().toISOString();

  const conn = await pool.getConnection();
  try {
    await conn.beginTransaction();
    const [result] = await conn.execute(
      `INSERT INTO orders
        (user_id, service, pickup, destination, passengers, note,
         canteen, menu, food_estimate, item_category, weight_kg, photo,
         status, created_at, updated_at)
       VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, 'waiting', ?, ?)`,
      [
        str(req.body.userId) || null, f.service, f.pickup, f.destination,
        f.passengers, f.note, f.canteen, f.menu, f.foodEstimate,
        f.itemCategory, f.weightKg, f.photo, now, now,
      ]
    );
    const number = '#KMH' + String(122 + result.insertId).padStart(5, '0');
    await conn.execute('UPDATE orders SET order_number = ? WHERE id = ?', [
      number,
      result.insertId,
    ]);
    await conn.commit();
    res.status(201).json(toJson(await byId(result.insertId)));
  } catch (e) {
    await conn.rollback();
    throw e;
  } finally {
    conn.release();
  }
}));

// ── GET /orders : daftar pesanan (riwayat), terbaru di atas ──
app.get('/orders', wrap(async (req, res) => {
  const userId = str(req.query.userId);
  const [rows] = userId
    ? await pool.execute('SELECT * FROM orders WHERE user_id = ? ORDER BY id DESC', [userId])
    : await pool.execute('SELECT * FROM orders ORDER BY id DESC');
  res.json(rows.map(toJson));
}));

// ── GET /orders/:id : detail satu pesanan ──
app.get('/orders/:id', wrap(async (req, res) => {
  const row = await byId(req.params.id);
  if (!row) return res.status(404).json({ message: 'Pesanan tidak ditemukan.' });
  res.json(toJson(row));
}));

// ── PUT /orders/:id : ubah pesanan (FR-02) ──
app.put('/orders/:id', wrap(async (req, res) => {
  const row = await byId(req.params.id);
  if (!row) return res.status(404).json({ message: 'Pesanan tidak ditemukan.' });

  // [VALIDATION] Hanya boleh diubah saat masih menunggu driver.
  if (row.status !== 'waiting') {
    return res
      .status(409)
      .json({ message: 'Pesanan sudah diterima driver dan tidak bisa diubah.' });
  }
  const body = { ...req.body, service: row.service };
  const error = validateOrder(body);
  if (error) return res.status(400).json({ message: error });

  const f = fields(body);
  await pool.execute(
    `UPDATE orders SET pickup = ?, destination = ?, passengers = ?, note = ?,
            canteen = ?, menu = ?, food_estimate = ?, item_category = ?,
            weight_kg = ?, photo = ?, updated_at = ?
      WHERE id = ?`,
    [
      f.pickup, f.destination, f.passengers, f.note, f.canteen, f.menu,
      f.foodEstimate, f.itemCategory, f.weightKg, f.photo,
      new Date().toISOString(), row.id,
    ]
  );
  res.json(toJson(await byId(row.id)));
}));

// ── PATCH /orders/:id/cancel : batalkan (FR-03, soft delete) ──
app.patch('/orders/:id/cancel', wrap(async (req, res) => {
  const row = await byId(req.params.id);
  if (!row) return res.status(404).json({ message: 'Pesanan tidak ditemukan.' });
  if (!CANCELLABLE.includes(row.status)) {
    return res.status(409).json({ message: 'Pesanan ini tidak dapat dibatalkan.' });
  }
  const reason = str(req.body.reason);
  if (!reason) return res.status(400).json({ message: 'Alasan pembatalan wajib diisi.' });

  await pool.execute(
    `UPDATE orders SET status = 'cancelled', cancel_reason = ?, updated_at = ? WHERE id = ?`,
    [reason, new Date().toISOString(), row.id]
  );
  res.json(toJson(await byId(row.id)));
}));

// ── PATCH /orders/:id/advance : simulasi driver (FR-04) ──
app.patch('/orders/:id/advance', wrap(async (req, res) => {
  const row = await byId(req.params.id);
  if (!row) return res.status(404).json({ message: 'Pesanan tidak ditemukan.' });

  const at = FLOW.indexOf(row.status);
  if (at < 0 || at === FLOW.length - 1) return res.json(toJson(row));

  await pool.execute('UPDATE orders SET status = ?, updated_at = ? WHERE id = ?', [
    FLOW[at + 1], new Date().toISOString(), row.id,
  ]);
  res.json(toJson(await byId(row.id)));
}));

// ── Auth: normalisasi & validasi ──
function normalizeIdentifier(raw) {
  let v = String(raw || '').trim().toLowerCase();
  if (v.includes('@')) return v;
  v = v.replace(/[\s\-+]/g, '');
  if (v.startsWith('62')) v = '0' + v.substring(2);
  return v;
}
const EMAIL_RE = /^[\w.\-+]+@[\w\-]+(\.[\w\-]+)+$/;
const PHONE_RE = /^(08|62)\d{8,11}$/;
const isValidIdentifier = (raw) =>
  EMAIL_RE.test(raw) || PHONE_RE.test(raw.replace(/[\s\-+]/g, ''));
const isValidPassword = (p) => p.length >= 8 && /[A-Za-z]/.test(p) && /\d/.test(p);

// ── POST /auth/register ──
app.post('/auth/register', wrap(async (req, res) => {
  const name = str(req.body.name);
  const raw = str(req.body.identifier);
  const password = String(req.body.password || '');

  if (name.length < 3 || !/^[a-zA-Z\s.'\-]+$/.test(name)) {
    return res.status(400).json({ message: 'Nama minimal 3 karakter dan hanya berisi huruf.' });
  }
  if (!isValidIdentifier(raw)) {
    return res.status(400).json({ message: 'Masukkan email atau nomor HP yang valid.' });
  }
  if (!isValidPassword(password)) {
    return res.status(400).json({ message: 'Kata sandi minimal 8 karakter, berisi huruf dan angka.' });
  }

  const identifier = normalizeIdentifier(raw);
  const [exist] = await pool.execute('SELECT id FROM users WHERE identifier = ?', [identifier]);
  if (exist.length > 0) {
    return res.status(409).json({
      message: identifier.includes('@') ? 'Email sudah terdaftar.' : 'Nomor HP sudah terdaftar.',
    });
  }

  const hash = await bcrypt.hash(password, 10);
  const [r] = await pool.execute(
    'INSERT INTO users (name, identifier, password_hash, created_at) VALUES (?, ?, ?, ?)',
    [name, identifier, hash, new Date().toISOString()]
  );
  res.status(201).json({ id: r.insertId, name, identifier });
}));

// ── POST /auth/login ──
app.post('/auth/login', wrap(async (req, res) => {
  const identifier = normalizeIdentifier(req.body.identifier);
  const password = String(req.body.password || '');

  const [rows] = await pool.execute('SELECT * FROM users WHERE identifier = ?', [identifier]);
  const user = rows[0];
  if (!user || !(await bcrypt.compare(password, user.password_hash))) {
    return res.status(401).json({ message: 'Email/nomor HP atau kata sandi salah.' });
  }
  res.json({ id: user.id, name: user.name, identifier: user.identifier });
}));

// ── Siapkan database dan tabel, lalu jalankan server ──
async function start() {
  const boot = await mysql.createConnection(DB_CONFIG);
  await boot.query(
    `CREATE DATABASE IF NOT EXISTS \`${DB_NAME}\` CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci`
  );
  await boot.end();

  pool = mysql.createPool({ ...DB_CONFIG, database: DB_NAME, connectionLimit: 10 });

  await pool.query(`
    CREATE TABLE IF NOT EXISTS orders (
      id            INT AUTO_INCREMENT PRIMARY KEY,
      order_number  VARCHAR(20),
      user_id       VARCHAR(100),
      service       VARCHAR(30)  NOT NULL,
      pickup        VARCHAR(255) NOT NULL,
      destination   VARCHAR(255) NOT NULL,
      passengers    INT          NOT NULL DEFAULT 1,
      note          TEXT         NOT NULL,
      canteen       VARCHAR(255),
      menu          VARCHAR(255),
      food_estimate INT          NOT NULL DEFAULT 0,
      item_category VARCHAR(100),
      weight_kg     DOUBLE NULL,
      photo         LONGTEXT,
      status        VARCHAR(30)  NOT NULL DEFAULT 'waiting',
      cancel_reason VARCHAR(255),
      created_at    VARCHAR(40)  NOT NULL,
      updated_at    VARCHAR(40)  NOT NULL,
      INDEX idx_user (user_id)
    ) CHARACTER SET utf8mb4
  `);

  // Migrasi untuk tabel lama: tambah kolom weight_kg bila belum ada.
  try {
    await pool.query('ALTER TABLE orders ADD COLUMN weight_kg DOUBLE NULL');
    console.log('Kolom weight_kg ditambahkan.');
  } catch (e) {
    if (e.errno !== 1060) throw e; // 1060 = kolom sudah ada, abaikan
  }

  await pool.query(`
    CREATE TABLE IF NOT EXISTS users (
      id            INT AUTO_INCREMENT PRIMARY KEY,
      name          VARCHAR(100) NOT NULL,
      identifier    VARCHAR(100) NOT NULL UNIQUE,
      password_hash VARCHAR(100) NOT NULL,
      created_at    VARCHAR(40)  NOT NULL
    ) CHARACTER SET utf8mb4
  `);

  // Akun contoh (dibuat jika belum ada): yaya@komah.com & 081234567890.
  const demoHash = await bcrypt.hash('komah123', 10);
  for (const id of ['yaya@komah.com', '081234567890']) {
    const [e] = await pool.execute('SELECT id FROM users WHERE identifier = ?', [id]);
    if (e.length === 0) {
      await pool.execute(
        'INSERT INTO users (name, identifier, password_hash, created_at) VALUES (?, ?, ?, ?)',
        ['Yaya', id, demoHash, new Date().toISOString()]
      );
    }
  }
  
  // Inisialisasi tabel & seed data untuk Alamat Favorit, Order Tracking, dan Titik Populer.
  await initFavoriteAddressesTable(pool);
  await initOrderTrackingTables(pool);
  await initCampusSpotsTables(pool);
  await initRatingKomplainTables(pool);

  // Daftarkan rute tambahan (Alamat Favorit, Order Tracking, Titik Populer Kampus, Modul 5).
  registerFavoriteAddressRoutes(app, () => pool, wrap);
  registerOrderTrackingRoutes(app, () => pool, wrap);
  registerCampusSpotRoutes(app, () => pool, wrap);
  registerRatingKomplainRoutes(app, () => pool, wrap);

  const PORT = 3000;
  app.listen(PORT, '0.0.0.0', () =>
    console.log(`KOMah API (MySQL) berjalan di http://localhost:${PORT}`)
  );
}

start().catch((err) => {
  console.error('Gagal memulai server:', err.message);
  console.error('Pastikan MySQL menyala dan DB_CONFIG di server.js sudah benar.');
  process.exit(1);
});