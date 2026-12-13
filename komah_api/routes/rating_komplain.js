const str = (v) => (typeof v === 'string' ? v.trim() : '');

const REVIEW_TAGS = ['Ramah', 'Tepat waktu', 'Aman', 'Motor bersih'];

const COMPLAINT_CATEGORIES = [
  'Driver tidak sopan',
  'Pesanan tidak sesuai',
  'Terlambat',
  'Tarif tidak sesuai',
  'Lainnya',
];

const COMPLAINT_STATUSES = ['Diajukan', 'Diproses', 'Selesai'];

const CONTACT_RELATIONSHIPS = ['Orang tua', 'Saudara', 'Teman', 'Lainnya'];

const INDO_MONTHS = [
  'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
  'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des',
];

function formatIndoDate(input) {
  const d = input ? new Date(input) : new Date();
  const valid = Number.isNaN(d.getTime()) ? new Date() : d;
  return `${valid.getDate()} ${INDO_MONTHS[valid.getMonth()]} ${valid.getFullYear()}`;
}

function formatIndoDateTime(input) {
  const d = input ? new Date(input) : new Date();
  const valid = Number.isNaN(d.getTime()) ? new Date() : d;
  const hh = String(valid.getHours()).padStart(2, '0');
  const mm = String(valid.getMinutes()).padStart(2, '0');
  return `${formatIndoDate(valid)} · ${hh}.${mm}`;
}

function parseTags(raw) {
  if (Array.isArray(raw)) {
    return raw.map((t) => str(t)).filter((t) => REVIEW_TAGS.includes(t));
  }
  if (typeof raw === 'string' && raw.trim().length > 0) {
    return raw
      .split(',')
      .map((t) => t.trim())
      .filter((t) => REVIEW_TAGS.includes(t));
  }
  return [];
}

function extractPhoneDigits(raw) {
  let digits = str(raw).replace(/[\s\-().]/g, '');
  if (digits.startsWith('+62')) {
    digits = '0' + digits.slice(3);
  } else if (digits.startsWith('62')) {
    digits = '0' + digits.slice(2);
  }
  return digits;
}

function isValidPhone(raw) {
  const digits = extractPhoneDigits(raw);
  return /^0\d{9,12}$/.test(digits);
}

function toReviewJson(r) {
  return {
    id: Number(r.id),
    userId: r.user_id,
    orderId: r.order_id,
    driverName: r.driver_name,
    orderDateLabel: r.order_date_label,
    rating: Number(r.rating),
    tags: parseTags(r.tags),
    comment: r.comment || '',
    createdAt: r.created_at,
    updatedAt: r.updated_at,
  };
}

function toComplaintJson(r) {
  return {
    id: Number(r.id),
    complaintNumber: r.complaint_number,
    userId: r.user_id,
    orderId: r.order_id,
    driverName: r.driver_name,
    routeLabel: r.route_label,
    dateLabel: r.date_label,
    category: r.category,
    description: r.description,
    status: r.status,
    submittedAtLabel: r.submitted_at_label,
    processedAtLabel: r.processed_at_label || null,
    resolvedAtLabel: r.resolved_at_label || null,
    createdAt: r.created_at,
    updatedAt: r.updated_at,
  };
}

function toEmergencyContactJson(r) {
  return {
    id: Number(r.id),
    userId: r.user_id,
    name: r.name,
    relationship: r.relationship,
    phone: r.phone,
    createdAt: r.created_at,
    updatedAt: r.updated_at,
  };
}

// Ambil informasi pesanan & driver dari tabel tracking_orders.
async function resolveOrderInfo(pool, requestedOrderId, preferredStatus = 'completed') {
  const cleanId = str(requestedOrderId);
  if (cleanId) {
    const [byId] = await pool.execute('SELECT * FROM tracking_orders WHERE id = ?', [cleanId]);
    if (byId.length > 0) return byId[0];
  }
  const [byStatus] = await pool.execute(
    'SELECT * FROM tracking_orders WHERE status = ? ORDER BY sort_order ASC LIMIT 1',
    [preferredStatus]
  );
  if (byStatus.length > 0) return byStatus[0];

  const [anyRows] = await pool.execute(
    'SELECT * FROM tracking_orders ORDER BY sort_order ASC LIMIT 1'
  );
  return anyRows[0] || null;
}

// Simpan catatan notifikasi Modul 5 ke tabel notifications.
async function insertModul5Notification(pool, { id, userId, title, body, type, orderId }) {
  try {
    const [[{ minOrder }]] = await pool.execute(
      'SELECT COALESCE(MIN(sort_order), 0) AS minOrder FROM notifications'
    );
    const sortOrder = Number(minOrder) - 1;
    const notifId = id || `m5-${type}-${Date.now()}`;
    await pool.execute(
      `INSERT INTO notifications
        (id, user_id, modul_asal, title, body, time_label, type, order_id, is_read, sort_order)
       VALUES (?, ?, 'modul_5', ?, ?, 'Baru saja', ?, ?, 0, ?)
       ON DUPLICATE KEY UPDATE
        title = VALUES(title),
        body = VALUES(body),
        time_label = 'Baru saja',
        is_read = 0`,
      [notifId, userId || 'guest', title, body, type, orderId || '', sortOrder]
    );
  } catch (err) {
    console.error('Gagal mencatat notifikasi modul_5:', err.message);
  }
}

function validateContactBody(body) {
  const name = str(body.name);
  const relationship = str(body.relationship);
  const phone = str(body.phone);

  if (!name) {
    return { error: 'Nama lengkap wajib diisi', field: 'name' };
  }
  if (!CONTACT_RELATIONSHIPS.includes(relationship)) {
    return { error: 'Hubungan wajib diisi', field: 'relationship' };
  }
  if (!isValidPhone(phone)) {
    return {
      error: 'Nomor HP tidak valid, gunakan 10–13 digit',
      field: 'phone',
    };
  }
  return { name, relationship, phone };
}

async function initRatingKomplainTables(pool) {
  // 1. Tabel FR-17: Rating & Ulasan
  await pool.query(`
    CREATE TABLE IF NOT EXISTS reviews (
      id               INT AUTO_INCREMENT PRIMARY KEY,
      user_id          VARCHAR(100) NOT NULL DEFAULT 'guest',
      order_id         VARCHAR(32)  NOT NULL,
      driver_name      VARCHAR(100) NOT NULL,
      order_date_label VARCHAR(40)  NOT NULL,
      rating           INT          NOT NULL,
      tags             VARCHAR(255) NOT NULL DEFAULT '',
      comment          TEXT         NOT NULL,
      created_at       VARCHAR(40)  NOT NULL,
      updated_at       VARCHAR(40)  NOT NULL,
      INDEX idx_reviews_user (user_id)
    ) CHARACTER SET utf8mb4
  `);

  // 2. Tabel FR-18: Komplain (tanpa foto)
  await pool.query(`
    CREATE TABLE IF NOT EXISTS complaints (
      id                 INT AUTO_INCREMENT PRIMARY KEY,
      complaint_number   VARCHAR(20),
      user_id            VARCHAR(100) NOT NULL DEFAULT 'guest',
      order_id           VARCHAR(32)  NOT NULL,
      driver_name        VARCHAR(100) NOT NULL,
      route_label        VARCHAR(255) NOT NULL,
      date_label         VARCHAR(40)  NOT NULL,
      category           VARCHAR(60)  NOT NULL,
      description        TEXT         NOT NULL,
      status             VARCHAR(20)  NOT NULL DEFAULT 'Diajukan',
      submitted_at_label VARCHAR(50)  NOT NULL,
      processed_at_label VARCHAR(50),
      resolved_at_label  VARCHAR(50),
      created_at         VARCHAR(40)  NOT NULL,
      updated_at         VARCHAR(40)  NOT NULL,
      INDEX idx_complaints_user (user_id)
    ) CHARACTER SET utf8mb4
  `);

  // 3. Tabel FR-19: Kontak Darurat
  await pool.query(`
    CREATE TABLE IF NOT EXISTS emergency_contacts (
      id           INT AUTO_INCREMENT PRIMARY KEY,
      user_id      VARCHAR(100) NOT NULL DEFAULT 'guest',
      name         VARCHAR(100) NOT NULL,
      relationship VARCHAR(40)  NOT NULL,
      phone        VARCHAR(30)  NOT NULL,
      created_at   VARCHAR(40)  NOT NULL,
      updated_at   VARCHAR(40)  NOT NULL,
      INDEX idx_contacts_user (user_id)
    ) CHARACTER SET utf8mb4
  `);

  // 4. Tabel relasi Pesanan <-> Driver terpilih (integrasi Modul 1, Modul 3, & Modul 5)
  await pool.query(`
    CREATE TABLE IF NOT EXISTS order_drivers (
      order_key      VARCHAR(40)  PRIMARY KEY,
      numeric_id     INT          NULL,
      user_id        VARCHAR(100) NOT NULL DEFAULT 'guest',
      driver_id      VARCHAR(32)  NOT NULL DEFAULT '1',
      driver_name    VARCHAR(100) NOT NULL,
      driver_vehicle VARCHAR(100) NOT NULL,
      driver_plate   VARCHAR(40)  NOT NULL,
      driver_rating  DOUBLE       NOT NULL DEFAULT 4.8,
      updated_at     VARCHAR(40)  NOT NULL,
      INDEX idx_order_drivers_num (numeric_id),
      INDEX idx_order_drivers_user (user_id)
    ) CHARACTER SET utf8mb4
  `);

  // Tambahkan 1 contoh pesanan selesai milik driver Nadia di tracking_orders bila belum ada,
  // agar selain Budi ada driver selesai lain yang siap diberi ulasan sejak awal.
  const [nadiaSeed] = await pool.execute(
    'SELECT id FROM tracking_orders WHERE id = ?',
    ['#KM-02419']
  );
  if (nadiaSeed.length === 0) {
    await pool.execute(
      `INSERT INTO tracking_orders
        (id, user_id, type, order_date, pickup, destination, status,
         driver_name, driver_rating, driver_affiliation, driver_vehicle, driver_plate,
         duration_minutes, distance_km, total_cost, sort_order)
       VALUES
        ('#KM-02419', 'all', 'Antar orang', '2025-05-25T10:15:00.000',
         'Kos FTI UNAND', 'Gedung Kuliah E UNAND', 'completed',
         'Nadia', 4.9, 'Mahasiswa UNAND', 'Honda Scoopy', 'BA 1906 XX',
         10, 1.8, 7000, 2)`
    );
  }

  const now = new Date().toISOString();
  const demoUsers = ['yaya@komah.com', '081234567890', 'guest'];

  // Seed contoh awal Kontak Darurat bila tabel masih kosong
  const [[{ contactCnt }]] = await pool.query(
    'SELECT COUNT(*) AS contactCnt FROM emergency_contacts'
  );
  if (contactCnt === 0) {
    for (const userId of demoUsers) {
      await pool.execute(
        `INSERT INTO emergency_contacts (user_id, name, relationship, phone, created_at, updated_at)
         VALUES (?, 'Sari Putri', 'Saudara', '0812-3450-2408', ?, ?)`,
        [userId, now, now]
      );
    }
  }

  // Seed contoh awal Ulasan bila tabel masih kosong
  const [[{ reviewCnt }]] = await pool.query('SELECT COUNT(*) AS reviewCnt FROM reviews');
  if (reviewCnt === 0) {
    for (const userId of demoUsers) {
      await pool.execute(
        `INSERT INTO reviews
          (user_id, order_id, driver_name, order_date_label, rating, tags, comment, created_at, updated_at)
         VALUES (?, '#KM-02417', 'Budi', '24 Mei 2025', 5, 'Ramah,Tepat waktu',
                 'Budi ramah dan datang tepat waktu. Perjalanan ke perpustakaan terasa aman.', ?, ?)`,
        [userId, now, now]
      );
    }
  }

  // Seed contoh awal Komplain (3 status sesuai Figma M5.10) bila tabel masih kosong
  const [[{ complaintCnt }]] = await pool.query(
    'SELECT COUNT(*) AS complaintCnt FROM complaints'
  );
  if (complaintCnt === 0) {
    const sampleComplaints = [
      {
        number: '#KP-00472',
        orderId: '#KM-02417',
        driverName: 'Budi',
        routeLabel: 'Asrama UNAND → Gedung Kuliah A',
        dateLabel: '18 Mei 2025',
        category: 'Pesanan tidak sesuai',
        description:
          'Titik tujuan di pesanan tidak sama dengan lokasi saya diturunkan.',
        status: 'Selesai',
        submittedAt: '18 Mei 2025 · 10.42',
        processedAt: '18 Mei 2025 · 13.15',
        resolvedAt: '18 Mei 2025 · 16.30',
      },
      {
        number: '#KP-00496',
        orderId: '#KM-02417',
        driverName: 'Budi',
        routeLabel: 'Halte FTI → Gedung PKM',
        dateLabel: '21 Mei 2025',
        category: 'Tarif tidak sesuai',
        description:
          'Tarif di aplikasi Rp7.000, tetapi saya diminta membayar Rp10.000.',
        status: 'Diproses',
        submittedAt: '21 Mei 2025 · 10.42',
        processedAt: '21 Mei 2025 · 13.15',
        resolvedAt: null,
      },
      {
        number: '#KP-00521',
        orderId: '#KM-02418',
        driverName: 'Budi',
        routeLabel: 'Gerbang UNAND → Perpustakaan Pusat',
        dateLabel: '24 Mei 2025',
        category: 'Terlambat',
        description:
          'Saya menunggu 20 menit di Gerbang UNAND tanpa kabar dari driver.',
        status: 'Diajukan',
        submittedAt: '24 Mei 2025 · 10.42',
        processedAt: null,
        resolvedAt: null,
      },
    ];

    for (const userId of demoUsers) {
      for (const item of sampleComplaints) {
        await pool.execute(
          `INSERT INTO complaints
            (complaint_number, user_id, order_id, driver_name, route_label, date_label,
             category, description, status, submitted_at_label, processed_at_label,
             resolved_at_label, created_at, updated_at)
           VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)`,
          [
            item.number,
            userId,
            item.orderId,
            item.driverName,
            item.routeLabel,
            item.dateLabel,
            item.category,
            item.description,
            item.status,
            item.submittedAt,
            item.processedAt,
            item.resolvedAt,
            now,
            now,
          ]
        );
      }
    }
  }
}

function registerRatingKomplainRoutes(app, getPool, wrap) {
  // ════════════════════════════════════════════════════════════════
  // INTEGRASI PESANAN & DRIVER TERPILIH (/order-drivers & /m5/user-orders)
  // ════════════════════════════════════════════════════════════════

  // Simpan driver yang dipilih pada Modul 3 untuk suatu pesanan ke MySQL
  app.post('/order-drivers', wrap(async (req, res) => {
    const pool = getPool();
    const numericId = req.body.numericId ? Number(req.body.numericId) : null;
    const orderKey =
      str(req.body.orderNumber) ||
      (numericId ? `#KMH${String(122 + numericId).padStart(5, '0')}` : '');
    const driverName = str(req.body.driverName);
    if (!orderKey || !driverName) {
      return res.status(400).json({ message: 'orderNumber dan driverName wajib diisi.' });
    }

    const userId = str(req.body.userId) || 'guest';
    const driverId = str(req.body.driverId) || '1';
    const driverVehicle = str(req.body.driverVehicle) || 'Honda BeAT';
    const driverPlate = str(req.body.driverPlate) || 'BA 2418 XX';
    const driverRating = Number(req.body.driverRating) || 4.8;
    const now = new Date().toISOString();

    await pool.execute(
      `INSERT INTO order_drivers
        (order_key, numeric_id, user_id, driver_id, driver_name, driver_vehicle, driver_plate, driver_rating, updated_at)
       VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)
       ON DUPLICATE KEY UPDATE
        numeric_id = COALESCE(VALUES(numeric_id), numeric_id),
        user_id = VALUES(user_id),
        driver_id = VALUES(driver_id),
        driver_name = VALUES(driver_name),
        driver_vehicle = VALUES(driver_vehicle),
        driver_plate = VALUES(driver_plate),
        driver_rating = VALUES(driver_rating),
        updated_at = VALUES(updated_at)`,
      [orderKey, numericId, userId, driverId, driverName, driverVehicle, driverPlate, driverRating, now]
    );

    res.status(201).json({
      orderKey,
      numericId,
      driverName,
      driverVehicle,
      driverPlate,
    });
  }));

  // Daftar pesanan user (gabungan tabel orders + order_drivers + tracking_orders + status sudah diulas)
  app.get('/m5/user-orders', wrap(async (req, res) => {
    const pool = getPool();
    const userId = str(req.query.userId) || 'guest';
    const filterStatus = str(req.query.status); // 'completed' | 'active' | ''

    // Ambil semua order_id yang sudah pernah diberi ulasan oleh user ini
    const [reviewRows] = await pool.execute(
      'SELECT order_id FROM reviews WHERE user_id = ?',
      [userId]
    );
    const reviewedSet = new Set(reviewRows.map((r) => String(r.order_id).trim()));

    // Ambil pemetaan driver terpilih
    const [driverRows] = await pool.execute('SELECT * FROM order_drivers');
    const byKey = new Map();
    const byNum = new Map();
    for (const d of driverRows) {
      byKey.set(String(d.order_key).trim(), d);
      if (d.numeric_id !== null && d.numeric_id !== undefined) {
        byNum.set(Number(d.numeric_id), d);
      }
    }

    // 1. Pesanan nyata dari tabel `orders` (Modul 1)
    const [realOrders] = await pool.execute(
      "SELECT * FROM orders WHERE (user_id = ? OR user_id IS NULL OR user_id = '') AND status != 'cancelled' ORDER BY id DESC",
      [userId]
    );

    const results = [];
    const seenIds = new Set();

    for (const o of realOrders) {
      const code = o.order_number || `#KMH${String(122 + o.id).padStart(5, '0')}`;
      const matchedDriver = byKey.get(code) || byNum.get(Number(o.id)) || null;
      const isDone = o.status === 'done';
      const isActive =
        o.status === 'driver_found' ||
        o.status === 'driver_on_the_way' ||
        o.status === 'in_progress';

      // Hanya tampilkan pesanan yang sudah punya driver atau sudah selesai
      if (!isDone && !isActive && !matchedDriver) continue;
      if (filterStatus === 'completed' && !isDone) continue;
      if (filterStatus === 'active' && !isActive) continue;

      seenIds.add(code);
      results.push({
        id: code,
        numericOrderId: Number(o.id),
        type: o.service,
        date: o.created_at,
        dateLabel: formatIndoDate(o.created_at),
        pickup: o.pickup,
        destination: o.destination,
        status: isDone ? 'completed' : 'inProgress',
        rawStatus: o.status,
        hasReview: reviewedSet.has(code),
        driver: {
          name: matchedDriver ? matchedDriver.driver_name : 'Budi',
          vehicle: matchedDriver ? matchedDriver.driver_vehicle : 'Honda BeAT',
          plate: matchedDriver ? matchedDriver.driver_plate : 'BA 2418 XX',
          rating: matchedDriver ? Number(matchedDriver.driver_rating) : 4.8,
        },
      });
    }

    // 2. Tambahkan data referensi dari `tracking_orders` bila belum masuk daftar
    const [trackedRows] = await pool.execute(
      "SELECT * FROM tracking_orders WHERE user_id = ? OR user_id = 'all' ORDER BY sort_order ASC",
      [userId]
    );
    for (const t of trackedRows) {
      if (seenIds.has(t.id)) continue;
      const isDone = t.status === 'completed';
      const isActive = t.status === 'inProgress';
      if (filterStatus === 'completed' && !isDone) continue;
      if (filterStatus === 'active' && !isActive) continue;

      const matchedDriver = byKey.get(t.id) || null;
      results.push({
        id: t.id,
        numericOrderId: null,
        type: t.type,
        date: t.order_date,
        dateLabel: formatIndoDate(t.order_date),
        pickup: t.pickup,
        destination: t.destination,
        status: isDone ? 'completed' : 'inProgress',
        rawStatus: t.status,
        hasReview: reviewedSet.has(t.id),
        driver: {
          name: matchedDriver ? matchedDriver.driver_name : (t.driver_name || 'Budi'),
          vehicle: matchedDriver ? matchedDriver.driver_vehicle : (t.driver_vehicle || 'Honda BeAT'),
          plate: matchedDriver ? matchedDriver.driver_plate : (t.driver_plate || 'BA 2418 XX'),
          rating: matchedDriver ? Number(matchedDriver.driver_rating) : Number(t.driver_rating || 4.8),
        },
      });
    }

    res.json(results);
  }));

  // ════════════════════════════════════════════════════════════════
  // FR-17: RATING & ULASAN (/reviews)
  // ════════════════════════════════════════════════════════════════

  app.get('/reviews', wrap(async (req, res) => {
    const pool = getPool();
    const userId = str(req.query.userId) || 'guest';
    const [rows] = await pool.execute(
      'SELECT * FROM reviews WHERE user_id = ? ORDER BY id DESC',
      [userId]
    );
    res.json(rows.map(toReviewJson));
  }));

  app.get('/reviews/:id', wrap(async (req, res) => {
    const pool = getPool();
    const [rows] = await pool.execute('SELECT * FROM reviews WHERE id = ?', [req.params.id]);
    if (rows.length === 0) {
      return res.status(404).json({ message: 'Ulasan tidak ditemukan.' });
    }
    res.json(toReviewJson(rows[0]));
  }));

  app.post('/reviews', wrap(async (req, res) => {
    const pool = getPool();
    const rating = Number(req.body.rating);
    if (!Number.isInteger(rating) || rating < 1 || rating > 5) {
      return res.status(400).json({ message: 'Pilih rating terlebih dahulu' });
    }

    const comment = str(req.body.comment);
    if (comment.length > 500) {
      return res.status(400).json({ message: 'Ulasan maksimal 500 karakter.' });
    }

    const tags = parseTags(req.body.tags);
    const userId = str(req.body.userId) || 'guest';
    const tracked = await resolveOrderInfo(pool, req.body.orderId, 'completed');

    const orderId = str(req.body.orderId) || (tracked ? tracked.id : '#KM-02417');
    const driverName =
      str(req.body.driverName) || (tracked && tracked.driver_name ? tracked.driver_name : 'Budi');
    const orderDateLabel =
      str(req.body.orderDateLabel) ||
      formatIndoDate(tracked ? tracked.order_date : new Date());
    const now = new Date().toISOString();

    const [result] = await pool.execute(
      `INSERT INTO reviews
        (user_id, order_id, driver_name, order_date_label, rating, tags, comment, created_at, updated_at)
       VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)`,
      [userId, orderId, driverName, orderDateLabel, rating, tags.join(','), comment, now, now]
    );

    await insertModul5Notification(pool, {
      id: `m5-review-${result.insertId}`,
      userId,
      title: `Ulasan untuk ${driverName} tersimpan`,
      body: `Terima kasih! Penilaian ${rating} bintang pada pesanan ${orderId} sudah tercatat.`,
      type: 'reviewSaved',
      orderId,
    });

    const [rows] = await pool.execute('SELECT * FROM reviews WHERE id = ?', [result.insertId]);
    res.status(201).json(toReviewJson(rows[0]));
  }));

  app.put('/reviews/:id', wrap(async (req, res) => {
    const pool = getPool();
    const [existing] = await pool.execute('SELECT * FROM reviews WHERE id = ?', [req.params.id]);
    if (existing.length === 0) {
      return res.status(404).json({ message: 'Ulasan tidak ditemukan.' });
    }

    const rating = Number(req.body.rating);
    if (!Number.isInteger(rating) || rating < 1 || rating > 5) {
      return res.status(400).json({ message: 'Pilih rating terlebih dahulu' });
    }

    const comment = str(req.body.comment);
    if (comment.length > 500) {
      return res.status(400).json({ message: 'Ulasan maksimal 500 karakter.' });
    }

    const tags = parseTags(req.body.tags);
    const now = new Date().toISOString();

    await pool.execute(
      'UPDATE reviews SET rating = ?, tags = ?, comment = ?, updated_at = ? WHERE id = ?',
      [rating, tags.join(','), comment, now, req.params.id]
    );

    const [rows] = await pool.execute('SELECT * FROM reviews WHERE id = ?', [req.params.id]);
    res.json(toReviewJson(rows[0]));
  }));

  app.delete('/reviews/:id', wrap(async (req, res) => {
    const pool = getPool();
    const [existing] = await pool.execute('SELECT * FROM reviews WHERE id = ?', [req.params.id]);
    if (existing.length === 0) {
      return res.status(404).json({ message: 'Ulasan tidak ditemukan.' });
    }

    await pool.execute('DELETE FROM reviews WHERE id = ?', [req.params.id]);
    res.json({ deleted: true, id: Number(req.params.id) });
  }));

  // ════════════════════════════════════════════════════════════════
  // FR-18: KOMPLAIN (/complaints) — TANPA FOTO
  // ════════════════════════════════════════════════════════════════

  app.get('/complaints', wrap(async (req, res) => {
    const pool = getPool();
    const userId = str(req.query.userId) || 'guest';
    const [rows] = await pool.execute(
      'SELECT * FROM complaints WHERE user_id = ? ORDER BY id DESC',
      [userId]
    );
    res.json(rows.map(toComplaintJson));
  }));

  app.get('/complaints/:id', wrap(async (req, res) => {
    const pool = getPool();
    const param = decodeURIComponent(req.params.id).trim();
    const userId = str(req.query.userId);
    let rows;
    if (/^\d+$/.test(param)) {
      [rows] = await pool.execute('SELECT * FROM complaints WHERE id = ?', [Number(param)]);
    } else {
      const code = param.startsWith('#') ? param : `#${param}`;
      if (userId) {
        [rows] = await pool.execute(
          'SELECT * FROM complaints WHERE complaint_number = ? AND user_id = ? ORDER BY id DESC LIMIT 1',
          [code, userId]
        );
      }
      if (!rows || rows.length === 0) {
        [rows] = await pool.execute(
          'SELECT * FROM complaints WHERE complaint_number = ? ORDER BY id DESC LIMIT 1',
          [code]
        );
      }
    }
    if (rows.length === 0) {
      return res.status(404).json({ message: 'Komplain tidak ditemukan.' });
    }
    res.json(toComplaintJson(rows[0]));
  }));

  app.post('/complaints', wrap(async (req, res) => {
    const pool = getPool();
    const category = str(req.body.category);
    const description = str(req.body.description);

    if (!COMPLAINT_CATEGORIES.includes(category)) {
      return res.status(400).json({ message: 'Pilih kategori komplain' });
    }
    if (!description) {
      return res.status(400).json({ message: 'Deskripsi wajib diisi.' });
    }
    if (description.length > 500) {
      return res.status(400).json({ message: 'Deskripsi maksimal 500 karakter.' });
    }

    const userId = str(req.body.userId) || 'guest';
    const tracked = await resolveOrderInfo(pool, req.body.orderId, 'completed');

    const orderId = str(req.body.orderId) || (tracked ? tracked.id : '#KM-02418');
    const driverName =
      str(req.body.driverName) || (tracked && tracked.driver_name ? tracked.driver_name : 'Budi');
    const routeLabel =
      str(req.body.routeLabel) ||
      (tracked ? `${tracked.pickup} → ${tracked.destination}` : 'Gerbang UNAND → Perpustakaan Pusat');
    const nowDate = new Date();
    const dateLabel = str(req.body.dateLabel) || formatIndoDate(nowDate);
    const submittedAtLabel = formatIndoDateTime(nowDate);
    const nowIso = nowDate.toISOString();

    const [result] = await pool.execute(
      `INSERT INTO complaints
        (user_id, order_id, driver_name, route_label, date_label, category, description,
         status, submitted_at_label, processed_at_label, resolved_at_label, created_at, updated_at)
       VALUES (?, ?, ?, ?, ?, ?, ?, 'Diajukan', ?, NULL, NULL, ?, ?)`,
      [
        userId,
        orderId,
        driverName,
        routeLabel,
        dateLabel,
        category,
        description,
        submittedAtLabel,
        nowIso,
        nowIso,
      ]
    );

    const complaintNumber = '#KP-' + String(521 + result.insertId).padStart(5, '0');
    await pool.execute('UPDATE complaints SET complaint_number = ? WHERE id = ?', [
      complaintNumber,
      result.insertId,
    ]);

    const [rows] = await pool.execute('SELECT * FROM complaints WHERE id = ?', [result.insertId]);
    res.status(201).json(toComplaintJson(rows[0]));
  }));

  app.put('/complaints/:id', wrap(async (req, res) => {
    const pool = getPool();
    const [existing] = await pool.execute('SELECT * FROM complaints WHERE id = ?', [
      req.params.id,
    ]);
    if (existing.length === 0) {
      return res.status(404).json({ message: 'Komplain tidak ditemukan.' });
    }

    const category = str(req.body.category) || existing[0].category;
    const description = str(req.body.description);
    if (!COMPLAINT_CATEGORIES.includes(category)) {
      return res.status(400).json({ message: 'Pilih kategori komplain' });
    }
    if (!description) {
      return res.status(400).json({ message: 'Deskripsi wajib diisi.' });
    }
    if (description.length > 500) {
      return res.status(400).json({ message: 'Deskripsi maksimal 500 karakter.' });
    }

    await pool.execute(
      'UPDATE complaints SET category = ?, description = ?, updated_at = ? WHERE id = ?',
      [category, description, new Date().toISOString(), req.params.id]
    );

    const [rows] = await pool.execute('SELECT * FROM complaints WHERE id = ?', [req.params.id]);
    res.json(toComplaintJson(rows[0]));
  }));

  app.delete('/complaints/:id', wrap(async (req, res) => {
    const pool = getPool();
    const [existing] = await pool.execute('SELECT * FROM complaints WHERE id = ?', [
      req.params.id,
    ]);
    if (existing.length === 0) {
      return res.status(404).json({ message: 'Komplain tidak ditemukan.' });
    }

    await pool.execute('DELETE FROM complaints WHERE id = ?', [req.params.id]);
    res.json({ deleted: true, id: Number(req.params.id) });
  }));

  // Fungsi bersama untuk mengubah status komplain (dipakai PATCH via curl & GET via browser demo)
  async function handleUpdateComplaintStatus(req, res) {
    const pool = getPool();
    const [existing] = await pool.execute('SELECT * FROM complaints WHERE id = ?', [
      req.params.id,
    ]);
    if (existing.length === 0) {
      return res.status(404).json({ message: 'Komplain tidak ditemukan.' });
    }

    const row = existing[0];
    let targetStatus = str(req.body && req.body.status) || str(req.query.status);

    // Bila status tidak dikirim, otomatis maju ke tahap berikutnya (Diajukan -> Diproses -> Selesai)
    if (!targetStatus) {
      const idx = COMPLAINT_STATUSES.indexOf(row.status);
      targetStatus =
        idx >= 0 && idx < COMPLAINT_STATUSES.length - 1
          ? COMPLAINT_STATUSES[idx + 1]
          : COMPLAINT_STATUSES[COMPLAINT_STATUSES.length - 1];
    }

    if (!COMPLAINT_STATUSES.includes(targetStatus)) {
      return res.status(400).json({
        message: 'Status tidak valid. Gunakan: Diajukan, Diproses, atau Selesai.',
      });
    }

    const nowTimeLabel = formatIndoDateTime(new Date());
    let processedAt = row.processed_at_label;
    let resolvedAt = row.resolved_at_label;

    if (targetStatus === 'Diajukan') {
      processedAt = null;
      resolvedAt = null;
    } else if (targetStatus === 'Diproses') {
      processedAt = processedAt || nowTimeLabel;
      resolvedAt = null;
    } else if (targetStatus === 'Selesai') {
      processedAt = processedAt || nowTimeLabel;
      resolvedAt = resolvedAt || nowTimeLabel;
    }

    await pool.execute(
      `UPDATE complaints
       SET status = ?, processed_at_label = ?, resolved_at_label = ?, updated_at = ?
       WHERE id = ?`,
      [targetStatus, processedAt, resolvedAt, new Date().toISOString(), row.id]
    );

    if (targetStatus !== row.status) {
      await insertModul5Notification(pool, {
        id: `m5-complaint-${row.id}-${targetStatus.toLowerCase()}`,
        userId: row.user_id,
        title: `Komplain ${row.complaint_number} ${targetStatus.toLowerCase()}`,
        body:
          targetStatus === 'Diproses'
            ? `Laporan "${row.category}" sedang diperiksa oleh tim KOMAh.`
            : targetStatus === 'Selesai'
              ? `Laporan "${row.category}" telah selesai ditinjau dan ditutup.`
              : `Status komplain diperbarui menjadi ${targetStatus}.`,
        type: 'complaintStatusChanged',
        orderId: row.order_id,
      });
    }

    const [updated] = await pool.execute('SELECT * FROM complaints WHERE id = ?', [row.id]);
    res.json(toComplaintJson(updated[0]));
  }

  // Endpoint demo ubah status komplain (PATCH untuk curl/REST, GET agar bisa langsung dari address bar browser)
  app.patch('/complaints/:id/status', wrap(handleUpdateComplaintStatus));
  app.get('/complaints/:id/demo-status', wrap(handleUpdateComplaintStatus));

  // ════════════════════════════════════════════════════════════════
  // FR-19: KONTAK DARURAT (/emergency-contacts)
  // ════════════════════════════════════════════════════════════════

  app.get('/emergency-contacts', wrap(async (req, res) => {
    const pool = getPool();
    const userId = str(req.query.userId) || 'guest';
    const [rows] = await pool.execute(
      'SELECT * FROM emergency_contacts WHERE user_id = ? ORDER BY id ASC',
      [userId]
    );
    res.json(rows.map(toEmergencyContactJson));
  }));

  app.get('/emergency-contacts/:id', wrap(async (req, res) => {
    const pool = getPool();
    const [rows] = await pool.execute('SELECT * FROM emergency_contacts WHERE id = ?', [
      req.params.id,
    ]);
    if (rows.length === 0) {
      return res.status(404).json({ message: 'Kontak darurat tidak ditemukan.' });
    }
    res.json(toEmergencyContactJson(rows[0]));
  }));

  app.post('/emergency-contacts', wrap(async (req, res) => {
    const pool = getPool();
    const checked = validateContactBody(req.body);
    if (checked.error) {
      return res.status(400).json({ message: checked.error, field: checked.field });
    }

    const userId = str(req.body.userId) || 'guest';
    const now = new Date().toISOString();
    const [result] = await pool.execute(
      `INSERT INTO emergency_contacts (user_id, name, relationship, phone, created_at, updated_at)
       VALUES (?, ?, ?, ?, ?, ?)`,
      [userId, checked.name, checked.relationship, checked.phone, now, now]
    );

    const [rows] = await pool.execute('SELECT * FROM emergency_contacts WHERE id = ?', [
      result.insertId,
    ]);
    res.status(201).json(toEmergencyContactJson(rows[0]));
  }));

  app.put('/emergency-contacts/:id', wrap(async (req, res) => {
    const pool = getPool();
    const [existing] = await pool.execute('SELECT * FROM emergency_contacts WHERE id = ?', [
      req.params.id,
    ]);
    if (existing.length === 0) {
      return res.status(404).json({ message: 'Kontak darurat tidak ditemukan.' });
    }

    const checked = validateContactBody(req.body);
    if (checked.error) {
      return res.status(400).json({ message: checked.error, field: checked.field });
    }

    await pool.execute(
      `UPDATE emergency_contacts
       SET name = ?, relationship = ?, phone = ?, updated_at = ?
       WHERE id = ?`,
      [checked.name, checked.relationship, checked.phone, new Date().toISOString(), req.params.id]
    );

    const [rows] = await pool.execute('SELECT * FROM emergency_contacts WHERE id = ?', [
      req.params.id,
    ]);
    res.json(toEmergencyContactJson(rows[0]));
  }));

  app.delete('/emergency-contacts/:id', wrap(async (req, res) => {
    const pool = getPool();
    const [existing] = await pool.execute('SELECT * FROM emergency_contacts WHERE id = ?', [
      req.params.id,
    ]);
    if (existing.length === 0) {
      return res.status(404).json({ message: 'Kontak darurat tidak ditemukan.' });
    }

    await pool.execute('DELETE FROM emergency_contacts WHERE id = ?', [req.params.id]);
    res.json({ deleted: true, id: Number(req.params.id) });
  }));
}

module.exports = {
  initRatingKomplainTables,
  registerRatingKomplainRoutes,
};
