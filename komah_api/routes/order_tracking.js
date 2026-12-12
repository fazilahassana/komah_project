const str = (v) => (typeof v === 'string' ? v.trim() : '');

// Baris MySQL -> JSON camelCase untuk Order (fitur Order Tracking).
function toTrackingOrderJson(r) {
  return {
    id: r.id,
    userId: r.user_id,
    type: r.type,
    date: r.order_date,
    pickup: r.pickup,
    destination: r.destination,
    status: r.status,
    driver: r.driver_name
      ? {
          name: r.driver_name,
          rating: Number(r.driver_rating || 0),
          affiliation: r.driver_affiliation || '',
          vehicle: r.driver_vehicle || '',
          plate: r.driver_plate || '',
        }
      : null,
    durationMinutes: Number(r.duration_minutes || 0),
    distanceKm: Number(r.distance_km || 0),
    totalCost: Number(r.total_cost || 0),
  };
}

// Baris MySQL -> JSON camelCase untuk AppNotification.
function toNotificationJson(r) {
  return {
    id: r.id,
    title: r.title,
    body: r.body,
    timeLabel: r.time_label,
    type: r.type,
    orderId: r.order_id,
    sourceModule: r.modul_asal || 'modul_1',
    isRead: Boolean(r.is_read),
  };
}

// Tambah kolom baru secara aman untuk tabel yang sudah ada (kompatibel MySQL 8 & MariaDB).
async function ensureColumn(pool, tableName, colName, colDef) {
  const [cols] = await pool.execute(
    `SELECT COLUMN_NAME
     FROM INFORMATION_SCHEMA.COLUMNS
     WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = ? AND COLUMN_NAME = ?`,
    [tableName, colName]
  );
  if (cols.length === 0) {
    await pool.query(`ALTER TABLE ${tableName} ADD COLUMN ${colName} ${colDef}`);
  }
}

function isFareEstimateType(type) {
  return [
    'fareEstimateChanged',
    'fare_estimate_changed',
    'estimasi_tarif_berubah',
    'fare_changed',
    'tarif_berubah',
  ].includes(type);
}

// Membuat tabel tracking_orders & notifications lalu isi seed awal jika kosong.
async function initOrderTrackingTables(pool) {
  await pool.query(`
    CREATE TABLE IF NOT EXISTS tracking_orders (
      id                 VARCHAR(32)  PRIMARY KEY,
      user_id            VARCHAR(100) NOT NULL DEFAULT 'all',
      type               VARCHAR(50)  NOT NULL,
      order_date         VARCHAR(40)  NOT NULL,
      pickup             VARCHAR(255) NOT NULL,
      destination        VARCHAR(255) NOT NULL,
      status             VARCHAR(20)  NOT NULL,
      driver_name        VARCHAR(100),
      driver_rating      DOUBLE,
      driver_affiliation VARCHAR(100),
      driver_vehicle     VARCHAR(100),
      driver_plate       VARCHAR(30),
      duration_minutes   INT          NOT NULL DEFAULT 0,
      distance_km        DOUBLE       NOT NULL DEFAULT 0,
      total_cost         INT          NOT NULL DEFAULT 0,
      sort_order         INT          NOT NULL DEFAULT 0
    ) CHARACTER SET utf8mb4
  `);

  await pool.query(`
    CREATE TABLE IF NOT EXISTS notifications (
      id         VARCHAR(120) PRIMARY KEY,
      user_id    VARCHAR(100) NOT NULL DEFAULT 'all',
      modul_asal VARCHAR(30)  NOT NULL DEFAULT 'modul_1',
      title      VARCHAR(120) NOT NULL,
      body       VARCHAR(255) NOT NULL,
      time_label VARCHAR(50)  NOT NULL,
      type       VARCHAR(30)  NOT NULL,
      order_id   VARCHAR(32)  NOT NULL,
      is_read    TINYINT(1)   NOT NULL DEFAULT 0,
      sort_order INT          NOT NULL DEFAULT 0
    ) CHARACTER SET utf8mb4
  `);
  await pool.query('ALTER TABLE notifications MODIFY COLUMN id VARCHAR(120) NOT NULL');
  await ensureColumn(pool, 'notifications', 'modul_asal', "VARCHAR(30) NOT NULL DEFAULT 'modul_1'");

  const [[{ orderCnt }]] = await pool.query('SELECT COUNT(*) AS orderCnt FROM tracking_orders');
  if (orderCnt === 0) {
    await pool.execute(
      `INSERT INTO tracking_orders
        (id, user_id, type, order_date, pickup, destination, status,
         driver_name, driver_rating, driver_affiliation, driver_vehicle, driver_plate,
         duration_minutes, distance_km, total_cost, sort_order)
       VALUES
        ('#KM-02418', 'all', 'Antar orang', '2025-05-24T09:00:00.000',
         'Kos Yaya, Limau Manis', 'Perpustakaan Pusat UNAND', 'inProgress',
         'Budi', 4.8, 'Mahasiswa UNAND', 'Honda Beat', 'BA 2418 XX',
         12, 2.4, 8000, 0),
        ('#KM-02417', 'all', 'Antar orang', '2025-05-23T14:30:00.000',
         'Gerbang UNAND, Limau Manis', 'Perpustakaan Pusat UNAND', 'completed',
         'Budi', 4.8, 'Mahasiswa UNAND', 'Honda Beat', 'BA 2418 XX',
         12, 2.4, 8000, 1)`
    );
  }

  const [[{ notifCnt }]] = await pool.query('SELECT COUNT(*) AS notifCnt FROM notifications');
  if (notifCnt === 0) {
    await pool.execute(
      `INSERT INTO notifications
        (id, user_id, modul_asal, title, body, time_label, type, order_id, is_read, sort_order)
       VALUES
        ('notif-1', 'all', 'modul_1', 'Driver menuju lokasi jemput',
         'Driver kamu sedang menuju titik jemput.', 'Baru saja', 'driverHeadingToPickup', '#KM-02418', 0, 0),
        ('notif-2', 'all', 'modul_1', 'Perjalanan dimulai',
         'Duduk nyaman, perjalananmu dimulai.', '10 menit lalu', 'tripStarted', '#KM-02418', 0, 1),
        ('notif-3', 'all', 'modul_1', 'Driver sudah tiba',
         'Driver menunggu di lokasi jemput.', '15 menit lalu', 'driverArrived', '#KM-02418', 0, 2),
        ('notif-4', 'all', 'modul_1', 'Pesanan selesai',
         'Terima kasih sudah bepergian bersama KOMah.', '1 jam lalu', 'orderCompleted', '#KM-02417', 0, 3)`
    );
  }

  const [[{ m2Cnt }]] = await pool.query(
    "SELECT COUNT(*) AS m2Cnt FROM notifications WHERE modul_asal = 'modul_2'"
  );
  if (m2Cnt === 0) {
    await pool.execute(
      `INSERT INTO notifications
        (id, user_id, modul_asal, title, body, time_label, type, order_id, is_read, sort_order)
       VALUES
        ('notif-m2-fare', 'all', 'modul_2', 'Estimasi tarif berubah',
         'Rute Fakultas Teknologi Informasi → Perpustakaan Pusat (1,5 km): estimasi tarif berubah dari Rp8.000 menjadi Rp10.000.',
         'Baru saja', 'fareEstimateChanged', '', 0, -1)
       ON DUPLICATE KEY UPDATE
        modul_asal = VALUES(modul_asal),
        title = VALUES(title),
        body = VALUES(body),
        time_label = VALUES(time_label),
        type = VALUES(type),
        order_id = VALUES(order_id)`
    );
  }
}

// Daftarkan endpoint Order Tracking & Notifikasi ke Express app.
function registerOrderTrackingRoutes(app, getPool, wrap) {
  // GET /tracking-orders?status=...&userId=...
  app.get('/tracking-orders', wrap(async (req, res) => {
    const pool = getPool();
    const status = str(req.query.status);
    const userId = str(req.query.userId);

    const conditions = [];
    const params = [];
    if (userId) {
      conditions.push("(user_id = ? OR user_id = 'all')");
      params.push(userId);
    }
    if (status === 'inProgress' || status === 'completed') {
      conditions.push('status = ?');
      params.push(status);
    }

    const where = conditions.length > 0 ? `WHERE ${conditions.join(' AND ')}` : '';
    const [rows] = await pool.execute(
      `SELECT * FROM tracking_orders ${where} ORDER BY sort_order ASC`,
      params
    );
    res.json(rows.map(toTrackingOrderJson));
  }));

  // GET /tracking-orders/:id
  app.get('/tracking-orders/:id', wrap(async (req, res) => {
    const pool = getPool();
    const id = decodeURIComponent(req.params.id);
    const [rows] = await pool.execute('SELECT * FROM tracking_orders WHERE id = ?', [id]);
    if (rows.length === 0) {
      return res.status(404).json({ message: 'Pesanan pelacakan tidak ditemukan.' });
    }
    res.json(toTrackingOrderJson(rows[0]));
  }));

  // PATCH /tracking-orders/:id/status
  app.patch('/tracking-orders/:id/status', wrap(async (req, res) => {
    const pool = getPool();
    const id = decodeURIComponent(req.params.id);
    const status = str(req.body.status);
    if (status !== 'inProgress' && status !== 'completed') {
      return res.status(400).json({ message: 'Status pesanan tidak valid.' });
    }

    const [existing] = await pool.execute('SELECT * FROM tracking_orders WHERE id = ?', [id]);
    if (existing.length === 0) {
      return res.status(404).json({ message: 'Pesanan pelacakan tidak ditemukan.' });
    }

    await pool.execute('UPDATE tracking_orders SET status = ? WHERE id = ?', [status, id]);
    const [rows] = await pool.execute('SELECT * FROM tracking_orders WHERE id = ?', [id]);
    res.json(toTrackingOrderJson(rows[0]));
  }));

  // GET /notifications?userId=...
  app.get('/notifications', wrap(async (req, res) => {
    const pool = getPool();
    const userId = str(req.query.userId);
    const [rows] = userId
      ? await pool.execute(
          "SELECT * FROM notifications WHERE user_id = ? OR user_id = 'all' ORDER BY sort_order ASC",
          [userId]
        )
      : await pool.execute('SELECT * FROM notifications ORDER BY sort_order ASC');
    res.json(rows.map(toNotificationJson));
  }));

  // POST /notifications (menyimpan notifikasi masuk dari FCM / Modul 2 ke daftar)
  app.post('/notifications', wrap(async (req, res) => {
    const pool = getPool();
    const rawId = str(req.body.id) || `fcm-${Date.now()}`;
    const id = rawId.slice(0, 120);
    const userId = str(req.body.userId) || 'all';
    const title = str(req.body.title) || 'Notifikasi baru KOMAH';
    const body = str(req.body.body) || '';
    const timeLabel = str(req.body.timeLabel) || 'Baru saja';
    const type = str(req.body.type) || 'driverHeadingToPickup';
    const rawOrderId = req.body.orderId === '' ? '' : str(req.body.orderId);
    const orderId = req.body.orderId !== undefined
      ? rawOrderId
      : (isFareEstimateType(type) ? '' : '#KM-02418');
    const sourceModule =
      str(req.body.sourceModule) ||
      str(req.body.modul_asal) ||
      str(req.body.modulAsal) ||
      (isFareEstimateType(type) ? 'modul_2' : 'modul_1');

    const [[{ minOrder }]] = await pool.execute(
      'SELECT COALESCE(MIN(sort_order), 0) AS minOrder FROM notifications'
    );
    const sortOrder = Number(minOrder) - 1;

    await pool.execute(
      `INSERT INTO notifications
        (id, user_id, modul_asal, title, body, time_label, type, order_id, is_read, sort_order)
       VALUES (?, ?, ?, ?, ?, ?, ?, ?, 0, ?)
       ON DUPLICATE KEY UPDATE
        modul_asal = VALUES(modul_asal),
        title = VALUES(title),
        body = VALUES(body),
        time_label = VALUES(time_label),
        type = VALUES(type),
        order_id = VALUES(order_id)`,
      [id, userId, sourceModule, title, body, timeLabel, type, orderId, sortOrder]
    );

    const [rows] = await pool.execute('SELECT * FROM notifications WHERE id = ?', [id]);
    res.status(201).json(toNotificationJson(rows[0]));
  }));

  // PATCH /notifications/:id/read
  app.patch('/notifications/:id/read', wrap(async (req, res) => {
    const pool = getPool();
    const id = decodeURIComponent(req.params.id);
    const [existing] = await pool.execute('SELECT * FROM notifications WHERE id = ?', [id]);
    if (existing.length === 0) {
      return res.status(404).json({ message: 'Notifikasi tidak ditemukan.' });
    }

    await pool.execute('UPDATE notifications SET is_read = 1 WHERE id = ?', [id]);
    const [rows] = await pool.execute('SELECT * FROM notifications WHERE id = ?', [id]);
    res.json(toNotificationJson(rows[0]));
  }));
}

module.exports = {
  initOrderTrackingTables,
  registerOrderTrackingRoutes,
};
