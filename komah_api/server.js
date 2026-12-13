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
const {
  initPaymentsTable,
  registerPaymentRoutes,
} = require('./routes/payments');
const {
  isFcmReady,
  sendTopicNotification,
} = require('./services/fcm_sender');

const ORDER_UPDATES_TOPIC = 'komah_order_updates';

// ── Konfigurasi Database: otomatis mendukung MySQL Lokal (XAMPP/Laragon) & TiDB Cloud Serverless (Railway) ──
function resolveDatabaseSettings() {
  const dbUrl =
    process.env.DATABASE_URL ||
    process.env.TIDB_URL ||
    process.env.MYSQL_URL ||
    '';

  let host =
    process.env.DB_HOST ||
    process.env.TIDB_HOST ||
    process.env.MYSQLHOST ||
    'localhost';
  let port = Number(
    process.env.DB_PORT ||
      process.env.TIDB_PORT ||
      process.env.MYSQLPORT ||
      3306
  );
  let user =
    process.env.DB_USER ||
    process.env.TIDB_USER ||
    process.env.MYSQLUSER ||
    'root';
  let password =
    process.env.DB_PASSWORD ??
    process.env.TIDB_PASSWORD ??
    process.env.MYSQLPASSWORD ??
    '';
  let dbName =
    process.env.DB_NAME ||
    process.env.TIDB_DATABASE ||
    process.env.MYSQLDATABASE ||
    'komah';

  if (dbUrl) {
    try {
      const parsed = new URL(dbUrl);
      if (parsed.hostname) host = parsed.hostname;
      if (parsed.port) port = Number(parsed.port);
      if (parsed.username) user = decodeURIComponent(parsed.username);
      if (parsed.password) password = decodeURIComponent(parsed.password);
      const pathDb = parsed.pathname.replace(/^\/+/, '').trim();
      if (pathDb) dbName = pathDb;
    } catch (err) {
      console.warn('Gagal mem-parsing DATABASE_URL, memakai variabel DB_*:', err.message);
    }
  }

  const sslEnv = String(process.env.DB_SSL || '').trim().toLowerCase();
  const needSsl =
    sslEnv === 'true' ||
    sslEnv === '1' ||
    (sslEnv !== 'false' &&
      sslEnv !== '0' &&
      (host.includes('tidbcloud.com') || port === 4000));

  const config = {
    host,
    port,
    user,
    password,
    ...(needSsl
      ? {
          ssl: {
            minVersion: 'TLSv1.2',
            rejectUnauthorized:
              process.env.DB_SSL_REJECT_UNAUTHORIZED !== 'false',
          },
        }
      : {}),
  };

  return { config, dbName, needSsl };
}

const { config: DB_CONFIG, dbName: DB_NAME, needSsl: DB_USE_SSL } =
  resolveDatabaseSettings();

const app = express();
app.use(cors());
app.use(express.json({ limit: '10mb' })); // foto dikirim base64 di dalam JSON

let pool;

// ── Endpoint Healthcheck untuk Railway & pengecekan koneksi lewat browser ──
app.get('/', (req, res) => {
  res.json({
    ok: true,
    service: 'KOMah REST API',
    database: DB_NAME,
    ssl: DB_USE_SSL,
    ready: Boolean(pool),
  });
});

app.get('/health', async (req, res) => {
  try {
    if (!pool) {
      return res.status(503).json({ ok: false, message: 'Database pool belum siap.' });
    }
    await pool.query('SELECT 1');
    res.json({
      ok: true,
      service: 'KOMah REST API',
      database: DB_NAME,
      ssl: DB_USE_SSL,
    });
  } catch (err) {
    res.status(500).json({ ok: false, error: err.message });
  }
});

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
    res
      .status(err.statusCode || 500)
      .json({ message: err.publicMessage || 'Terjadi kesalahan pada server.' });
  });

async function byId(id) {
  const [rows] = await pool.execute('SELECT * FROM orders WHERE id = ?', [id]);
  return rows[0] || null;
}

// ── Helper Notifikasi FCM Modul 1 (PRD: pesanan dibuat, dibatalkan & perubahan status) ──
function buildOrderNotificationMeta(row, eventKind) {
  const num = row.order_number || `#KMH-${row.id}`;
  const service = row.service || 'Pesanan';
  if (eventKind === 'created') {
    return {
      title: 'Pesanan berhasil dibuat',
      body: `${service} ${num} sedang mencari driver.`,
      type: 'orderCreated',
    };
  }
  if (eventKind === 'cancelled' || row.status === 'cancelled') {
    return {
      title: 'Pesanan dibatalkan',
      body: `${service} ${num} berhasil dibatalkan.`,
      type: 'orderCancelled',
    };
  }
  switch (row.status) {
    case 'driver_found':
      return {
        title: 'Driver ditemukan',
        body: `Driver telah menerima pesanan ${num} (${service}).`,
        type: 'orderDriverFound',
      };
    case 'driver_on_the_way':
      return {
        title: 'Driver menuju lokasi jemput',
        body: `Driver pesanan ${num} sedang bergerak ke ${row.pickup}.`,
        type: 'driverHeadingToPickup',
      };
    case 'in_progress':
      return {
        title: 'Perjalanan dimulai',
        body: `${service} ${num} sedang diantar menuju ${row.destination}.`,
        type: 'tripStarted',
      };
    case 'done':
      return {
        title: 'Pesanan selesai',
        body: `${service} ${num} sudah selesai. Terima kasih!`,
        type: 'orderCompleted',
      };
    default:
      return {
        title: 'Status pesanan diperbarui',
        body: `Status ${service} ${num} telah diperbarui.`,
        type: 'orderStatusChanged',
      };
  }
}

async function pushOrderFcmIfReady(row, eventKind) {
  if (!row || !isFcmReady()) return false;
  const meta = buildOrderNotificationMeta(row, eventKind);
  const eventKey = `${row.id}:${eventKind}:${row.status}`;
  const result = await sendTopicNotification({
    topic: ORDER_UPDATES_TOPIC,
    title: meta.title,
    body: meta.body,
    data: {
      type: meta.type,
      modul_asal: 'modul_1',
      sourceModule: 'modul_1',
      orderId: String(row.id),
      orderNumber: row.order_number || '',
      status: row.status || '',
      eventKey,
      title: meta.title,
      body: meta.body,
    },
  });
  return Boolean(result && result.ok);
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
    const createdRow = await byId(result.insertId);
    const fcmSent = await pushOrderFcmIfReady(createdRow, 'created');
    res.status(201).json({ ...toJson(createdRow), fcmSent });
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
  const cancelledRow = await byId(row.id);
  const fcmSent = await pushOrderFcmIfReady(cancelledRow, 'cancelled');
  res.json({ ...toJson(cancelledRow), fcmSent });
}));

// ── PATCH /orders/:id/advance : simulasi driver (FR-04) ──
app.patch('/orders/:id/advance', wrap(async (req, res) => {
  const row = await byId(req.params.id);
  if (!row) return res.status(404).json({ message: 'Pesanan tidak ditemukan.' });

  const at = FLOW.indexOf(row.status);
  if (at < 0 || at === FLOW.length - 1) return res.json(toJson(row));

  const nextStatus = FLOW[at + 1];
  await pool.execute('UPDATE orders SET status = ?, updated_at = ? WHERE id = ?', [
    nextStatus, new Date().toISOString(), row.id,
  ]);
  const updatedRow = await byId(row.id);
  let fcmSent = false;
  if (nextStatus === 'driver_found' && isFcmReady()) {
    const orderNumber = updatedRow.order_number || `#KM-${updatedRow.id}`;
    sendTopicNotification({
      topic: 'komah_driver_found',
      title: 'Driver Ditemukan!',
      body: `Driver menerima pesanan ${updatedRow.service} (${orderNumber}) dan segera menuju lokasi penjemputan.`,
      data: {
        type: 'driver_found',
        modul_asal: 'modul_3',
        orderId: String(updatedRow.id),
        orderNumber,
        driverId: '1',
        driverName: 'Budi',
        service: updatedRow.service,
        pickup: updatedRow.pickup || '',
        destination: updatedRow.destination || '',
      },
    }).catch(() => { });
    fcmSent = true;
  } else {
    fcmSent = await pushOrderFcmIfReady(updatedRow, 'status_changed');
  }
  res.json({ ...toJson(updatedRow), fcmSent });
}));

// ── GET /orders/:id/demo-advance : majukan status pesanan lewat browser untuk demo ──
app.get('/orders/:id/demo-advance', wrap(async (req, res) => {
  const row = await byId(req.params.id);
  if (!row) return res.status(404).json({ message: 'Pesanan tidak ditemukan.' });

  const at = FLOW.indexOf(row.status);
  if (at < 0 || at === FLOW.length - 1) {
    return res.json({ message: 'Status pesanan sudah di tahap akhir.', order: toJson(row) });
  }

  const nextStatus = FLOW[at + 1];
  await pool.execute('UPDATE orders SET status = ?, updated_at = ? WHERE id = ?', [
    nextStatus, new Date().toISOString(), row.id,
  ]);
  const updatedRow = await byId(row.id);
  const fcmSent = await pushOrderFcmIfReady(updatedRow, 'status_changed');
  res.json({
    message: `Status pesanan ${updatedRow.order_number} maju ke ${updatedRow.status}`,
    fcmSent,
    order: toJson(updatedRow),
  });
}));

// ── Auth: normalisasi & validasi ──
function normalizeIdentifier(raw) {
  let v = String(raw || '').trim().toLowerCase();
  if (v.includes('@')) return v;
  v = v.replace(/[\s\-+]/g, '');
  if (v.startsWith('62')) v = '0' + v.substring(2);
  return v;
}
function normalizePhone(raw) {
  let v = String(raw || '').trim().replace(/[\s\-+]/g, '');
  if (v.startsWith('62')) v = '0' + v.substring(2);
  return v;
}
const EMAIL_RE = /^[\w.\-+]+@[\w\-]+(\.[\w\-]+)+$/;
const PHONE_RE = /^(08|62)\d{8,11}$/;
const NIM_RE = /^\d{6,20}$/;
const isValidIdentifier = (raw) =>
  EMAIL_RE.test(raw) || PHONE_RE.test(raw.replace(/[\s\-+]/g, ''));
const isValidPassword = (p) => p.length >= 8 && /[A-Za-z]/.test(p) && /\d/.test(p);

function toUserJson(u) {
  const ident = String(u.identifier || '');
  const email = u.email || (ident.includes('@') ? ident : '');
  const phone = u.phone || (!ident.includes('@') ? ident : '');
  return {
    id: u.id,
    name: u.name,
    nim: u.nim || '',
    email,
    phone,
    identifier: ident,
    photo: u.photo || null,
  };
}

// ── POST /auth/register (SUP-01) ──
app.post('/auth/register', wrap(async (req, res) => {
  const name = str(req.body.name);
  const nim = str(req.body.nim);
  const rawEmail = str(req.body.email);
  const rawPhone = str(req.body.phone);
  const raw = str(req.body.identifier);
  const password = String(req.body.password || '');

  if (name.length < 3 || !/^[a-zA-Z\s.'\-]+$/.test(name)) {
    return res.status(400).json({ message: 'Nama minimal 3 karakter dan hanya berisi huruf.' });
  }
  if (!isValidPassword(password)) {
    return res.status(400).json({ message: 'Kata sandi minimal 8 karakter, berisi huruf dan angka.' });
  }

  const hasFullFields = Boolean(nim || rawEmail || rawPhone);
  if (hasFullFields) {
    if (!NIM_RE.test(nim)) {
      return res.status(400).json({ message: 'NIM wajib diisi dan hanya boleh angka (6-20 digit).' });
    }
    if (!EMAIL_RE.test(rawEmail.toLowerCase())) {
      return res.status(400).json({ message: 'Masukkan email yang valid.' });
    }
    if (!PHONE_RE.test(rawPhone.replace(/[\s\-+]/g, ''))) {
      return res.status(400).json({ message: 'Masukkan nomor HP yang valid (contoh: 08xxxx).' });
    }

    const email = rawEmail.toLowerCase();
    const phone = normalizePhone(rawPhone);
    const identifier = email;

    const [dupNim] = await pool.execute('SELECT id FROM users WHERE nim = ?', [nim]);
    if (dupNim.length > 0) {
      return res.status(409).json({ message: 'NIM sudah terdaftar.' });
    }
    const [dupEmail] = await pool.execute(
      'SELECT id FROM users WHERE identifier = ? OR email = ?',
      [email, email]
    );
    if (dupEmail.length > 0) {
      return res.status(409).json({ message: 'Email sudah terdaftar.' });
    }
    const [dupPhone] = await pool.execute(
      'SELECT id FROM users WHERE phone = ? OR identifier = ?',
      [phone, phone]
    );
    if (dupPhone.length > 0) {
      return res.status(409).json({ message: 'Nomor HP sudah terdaftar.' });
    }

    const hash = await bcrypt.hash(password, 10);
    const [r] = await pool.execute(
      'INSERT INTO users (name, identifier, nim, email, phone, password_hash, created_at) VALUES (?, ?, ?, ?, ?, ?, ?)',
      [name, identifier, nim, email, phone, hash, new Date().toISOString()]
    );
    const [createdRows] = await pool.execute('SELECT * FROM users WHERE id = ?', [r.insertId]);
    return res.status(201).json(toUserJson(createdRows[0]));
  }

  if (!isValidIdentifier(raw)) {
    return res.status(400).json({ message: 'Masukkan email atau nomor HP yang valid.' });
  }

  const identifier = normalizeIdentifier(raw);
  const [exist] = await pool.execute('SELECT id FROM users WHERE identifier = ?', [identifier]);
  if (exist.length > 0) {
    return res.status(409).json({
      message: identifier.includes('@') ? 'Email sudah terdaftar.' : 'Nomor HP sudah terdaftar.',
    });
  }

  const hash = await bcrypt.hash(password, 10);
  const legacyEmail = identifier.includes('@') ? identifier : null;
  const legacyPhone = !identifier.includes('@') ? identifier : null;
  const [r] = await pool.execute(
    'INSERT INTO users (name, identifier, email, phone, password_hash, created_at) VALUES (?, ?, ?, ?, ?, ?)',
    [name, identifier, legacyEmail, legacyPhone, hash, new Date().toISOString()]
  );
  const [createdRows] = await pool.execute('SELECT * FROM users WHERE id = ?', [r.insertId]);
  res.status(201).json(toUserJson(createdRows[0]));
}));

// ── POST /auth/login (SUP-02) ──
app.post('/auth/login', wrap(async (req, res) => {
  const raw = str(req.body.identifier);
  const identifier = normalizeIdentifier(raw);
  const phoneNorm = normalizePhone(raw);
  const password = String(req.body.password || '');

  const [rows] = await pool.execute(
    'SELECT * FROM users WHERE identifier = ? OR email = ? OR phone = ? OR nim = ? LIMIT 1',
    [identifier, raw.toLowerCase(), phoneNorm, raw]
  );
  const user = rows[0];
  if (!user || !(await bcrypt.compare(password, user.password_hash))) {
    return res.status(401).json({ message: 'Email/nomor HP/NIM atau kata sandi salah.' });
  }
  res.json(toUserJson(user));
}));

// ── GET /auth/profile/:id (SUP-04) ──
app.get('/auth/profile/:id', wrap(async (req, res) => {
  const [rows] = await pool.execute('SELECT * FROM users WHERE id = ?', [req.params.id]);
  if (rows.length === 0) {
    return res.status(404).json({ message: 'Pengguna tidak ditemukan.' });
  }
  res.json(toUserJson(rows[0]));
}));

// ── PUT /auth/profile/:id (SUP-04) ──
app.put('/auth/profile/:id', wrap(async (req, res) => {
  const userId = Number(req.params.id);
  const [existingRows] = await pool.execute('SELECT * FROM users WHERE id = ?', [userId]);
  if (existingRows.length === 0) {
    return res.status(404).json({ message: 'Pengguna tidak ditemukan.' });
  }
  const current = existingRows[0];

  const name = str(req.body.name);
  const nim = str(req.body.nim);
  const rawEmail = str(req.body.email);
  const rawPhone = str(req.body.phone);
  const hasPhoto = req.body.photo !== undefined;
  const photo = hasPhoto ? (req.body.photo ? String(req.body.photo) : null) : current.photo;

  if (name.length < 3 || !/^[a-zA-Z\s.'\-]+$/.test(name)) {
    return res.status(400).json({ message: 'Nama minimal 3 karakter dan hanya berisi huruf.' });
  }
  if (!NIM_RE.test(nim)) {
    return res.status(400).json({ message: 'NIM wajib diisi dan hanya boleh angka (6-20 digit).' });
  }
  if (!EMAIL_RE.test(rawEmail.toLowerCase())) {
    return res.status(400).json({ message: 'Masukkan email yang valid.' });
  }
  if (!PHONE_RE.test(rawPhone.replace(/[\s\-+]/g, ''))) {
    return res.status(400).json({ message: 'Masukkan nomor HP yang valid (contoh: 08xxxx).' });
  }
  if (photo && photo.length > 7_000_000) {
    return res.status(400).json({ message: 'Ukuran foto profil terlalu besar.' });
  }

  const email = rawEmail.toLowerCase();
  const phone = normalizePhone(rawPhone);

  const [dupNim] = await pool.execute('SELECT id FROM users WHERE nim = ? AND id != ?', [nim, userId]);
  if (dupNim.length > 0) {
    return res.status(409).json({ message: 'NIM sudah digunakan akun lain.' });
  }
  const [dupEmail] = await pool.execute(
    'SELECT id FROM users WHERE (email = ? OR identifier = ?) AND id != ?',
    [email, email, userId]
  );
  if (dupEmail.length > 0) {
    return res.status(409).json({ message: 'Email sudah digunakan akun lain.' });
  }
  const [dupPhone] = await pool.execute(
    'SELECT id FROM users WHERE (phone = ? OR identifier = ?) AND id != ?',
    [phone, phone, userId]
  );
  if (dupPhone.length > 0) {
    return res.status(409).json({ message: 'Nomor HP sudah digunakan akun lain.' });
  }

  await pool.execute(
    'UPDATE users SET name = ?, nim = ?, email = ?, phone = ?, identifier = ?, photo = ? WHERE id = ?',
    [name, nim, email, phone, email, photo, userId]
  );
  const [updatedRows] = await pool.execute('SELECT * FROM users WHERE id = ?', [userId]);
  res.json(toUserJson(updatedRows[0]));
}));

// ── PUT /auth/password (SUP-03) ──
app.put('/auth/password', wrap(async (req, res) => {
  const userId = Number(req.body.userId);
  const currentPassword = String(req.body.currentPassword || '');
  const newPassword = String(req.body.newPassword || '');

  if (!userId) {
    return res.status(400).json({ message: 'Akun pengguna tidak valid.' });
  }
  const [rows] = await pool.execute('SELECT * FROM users WHERE id = ?', [userId]);
  if (rows.length === 0) {
    return res.status(404).json({ message: 'Pengguna tidak ditemukan.' });
  }
  const user = rows[0];
  if (!(await bcrypt.compare(currentPassword, user.password_hash))) {
    return res.status(401).json({ message: 'Kata sandi lama tidak sesuai.' });
  }
  if (!isValidPassword(newPassword)) {
    return res.status(400).json({ message: 'Kata sandi baru minimal 8 karakter, berisi huruf dan angka.' });
  }
  if (newPassword === currentPassword) {
    return res.status(400).json({ message: 'Kata sandi baru harus berbeda dari kata sandi lama.' });
  }

  const hash = await bcrypt.hash(newPassword, 10);
  await pool.execute('UPDATE users SET password_hash = ? WHERE id = ?', [hash, userId]);
  res.json({ ok: true, message: 'Kata sandi berhasil diubah.' });
}));

// ── Siapkan database dan tabel, lalu jalankan server ──
async function start() {
  try {
    const boot = await mysql.createConnection(DB_CONFIG);
    await boot.query(
      `CREATE DATABASE IF NOT EXISTS \`${DB_NAME}\` CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci`
    );
    await boot.end();
  } catch (bootErr) {
    console.warn(
      `Info init database (${DB_NAME}): ${bootErr.message}. Melanjutkan koneksi langsung ke database...`
    );
  }

  pool = mysql.createPool({
    ...DB_CONFIG,
    database: DB_NAME,
    connectionLimit: 10,
    waitForConnections: true,
    enableKeepAlive: true,
    keepAliveInitialDelay: 10000,
  });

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
    if (e.errno !== 1060 && e.code !== 'ER_DUP_FIELDNAME') throw e;
  }

  await pool.query(`
    CREATE TABLE IF NOT EXISTS users (
      id            INT AUTO_INCREMENT PRIMARY KEY,
      name          VARCHAR(100) NOT NULL,
      identifier    VARCHAR(100) NOT NULL UNIQUE,
      nim           VARCHAR(30)  NULL,
      email         VARCHAR(100) NULL,
      phone         VARCHAR(30)  NULL,
      photo         LONGTEXT     NULL,
      password_hash VARCHAR(100) NOT NULL,
      created_at    VARCHAR(40)  NOT NULL
    ) CHARACTER SET utf8mb4
  `);

  for (const colDef of [
    'nim VARCHAR(30) NULL',
    'email VARCHAR(100) NULL',
    'phone VARCHAR(30) NULL',
    'photo LONGTEXT NULL',
  ]) {
    try {
      await pool.query(`ALTER TABLE users ADD COLUMN ${colDef}`);
    } catch (e) {
      if (e.errno !== 1060 && e.code !== 'ER_DUP_FIELDNAME') throw e;
    }
  }

  // Akun contoh (dibuat jika belum ada): yaya@komah.com & 081234567890.
  const demoHash = await bcrypt.hash('komah123', 10);
  const demoSeeds = [
    { id: 'yaya@komah.com', nim: '2311521001', email: 'yaya@komah.com', phone: '081234567891' },
    { id: '081234567890', nim: '2311521002', email: 'yaya.hp@komah.com', phone: '081234567890' },
  ];
  for (const seed of demoSeeds) {
    const [e] = await pool.execute('SELECT id, nim, email, phone FROM users WHERE identifier = ?', [seed.id]);
    if (e.length === 0) {
      await pool.execute(
        'INSERT INTO users (name, identifier, nim, email, phone, password_hash, created_at) VALUES (?, ?, ?, ?, ?, ?, ?)',
        ['Yaya', seed.id, seed.nim, seed.email, seed.phone, demoHash, new Date().toISOString()]
      );
    } else {
      const row = e[0];
      if (!row.nim || !row.email || !row.phone) {
        await pool.execute(
          'UPDATE users SET nim = COALESCE(NULLIF(nim, ""), ?), email = COALESCE(NULLIF(email, ""), ?), phone = COALESCE(NULLIF(phone, ""), ?) WHERE id = ?',
          [seed.nim, seed.email, seed.phone, row.id]
        );
      }
    }
  }

  // Inisialisasi tabel & seed data untuk Alamat Favorit, Order Tracking, dan Titik Populer.
  await initFavoriteAddressesTable(pool);
  await initOrderTrackingTables(pool);
  await initCampusSpotsTables(pool);
  await initRatingKomplainTables(pool);
  await initPaymentsTable(pool);

  // Daftarkan rute tambahan (Alamat Favorit, Order Tracking, Titik Populer Kampus, Modul 5, Pembayaran).
  registerFavoriteAddressRoutes(app, () => pool, wrap);
  registerOrderTrackingRoutes(app, () => pool, wrap);
  registerCampusSpotRoutes(app, () => pool, wrap);
  registerRatingKomplainRoutes(app, () => pool, wrap);
  registerPaymentRoutes(app, () => pool, wrap);

  const PORT = Number(process.env.PORT) || 3000;
  app.listen(PORT, '0.0.0.0', () =>
    console.log(
      `KOMah API (${DB_USE_SSL ? 'TiDB Cloud TLS' : 'MySQL'}) berjalan di port ${PORT} (DB: ${DB_CONFIG.host}:${DB_CONFIG.port}/${DB_NAME})`
    )
  );
}

start().catch((err) => {
  console.error('Gagal memulai server:', err.message);
  console.error('Pastikan MySQL menyala dan DB_CONFIG di server.js sudah benar.');
  process.exit(1);
});