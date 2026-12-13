const {
  isFcmReady,
  formatRupiah,
  sendTopicNotification,
} = require('../services/fcm_sender');

const str = (v) => (typeof v === 'string' ? v.trim() : '');
const FARE_UPDATES_TOPIC = 'komah_fare_updates';
const DRIVER_FOUND_TOPIC = 'komah_driver_found';
const PAYMENT_UPDATES_TOPIC = 'komah_payment_updates';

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
  // Pada TiDB Cloud, MODIFY COLUMN pada PRIMARY KEY tidak didukung (dan kolom sudah VARCHAR(120)).
  try {
    await pool.query('ALTER TABLE notifications MODIFY COLUMN id VARCHAR(120) NOT NULL');
  } catch (_) {}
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
}

function registerOrderTrackingRoutes(app, getPool, wrap) {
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

  app.get('/tracking-orders/:id', wrap(async (req, res) => {
    const pool = getPool();
    const id = decodeURIComponent(req.params.id);
    const [rows] = await pool.execute('SELECT * FROM tracking_orders WHERE id = ?', [id]);
    if (rows.length === 0) {
      return res.status(404).json({ message: 'Pesanan pelacakan tidak ditemukan.' });
    }
    res.json(toTrackingOrderJson(rows[0]));
  }));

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

  app.patch('/notifications/read-all', wrap(async (req, res) => {
    const pool = getPool();
    const userId = str(req.body?.userId) || str(req.query.userId);
    if (userId) {
      await pool.execute(
        "UPDATE notifications SET is_read = 1 WHERE user_id = ? OR user_id = 'all'",
        [userId]
      );
    } else {
      await pool.execute('UPDATE notifications SET is_read = 1');
    }
    res.json({ ok: true });
  }));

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

  app.get('/fcm/status', wrap(async (req, res) => {
    res.json({
      ready: isFcmReady(),
      topic: FARE_UPDATES_TOPIC,
      driverFoundTopic: DRIVER_FOUND_TOPIC,
      paymentUpdatesTopic: PAYMENT_UPDATES_TOPIC,
    });
  }));

  app.post('/fcm/payment-status', wrap(async (req, res) => {
    const orderId = str(req.body.orderId) || '#KM-02418';
    const paymentCode = str(req.body.paymentCode) || '';
    const methodRaw = str(req.body.method).toLowerCase() === 'cash' ? 'cash' : 'qris';
    const methodLabel = methodRaw === 'cash' ? 'Cash' : 'QRIS';
    const amountNum = Number(req.body.amount);
    const amount = Number.isFinite(amountNum) && amountNum > 0 ? Math.round(amountNum) : 8000;
    const formattedAmount = str(req.body.formattedAmount) || formatRupiah(amount);
    const statusRaw = str(req.body.status).toLowerCase() || 'verified';
    const service = str(req.body.service) || 'Antar Orang';
    const pickup = str(req.body.pickup);
    const destination = str(req.body.destination);
    const driverName = str(req.body.driverName);

    let type = 'payment_verified';
    let title = 'Pembayaran Berhasil!';
    let body = `Pembayaran ${methodLabel} pesanan ${orderId} sebesar ${formattedAmount} telah dikonfirmasi (Lunas).`;

    if (statusRaw === 'verifying') {
      type = 'payment_verifying';
      title = 'Pembayaran Sedang Diverifikasi';
      body = `Pembayaran ${methodLabel} pesanan ${orderId} sebesar ${formattedAmount} sedang diverifikasi.`;
    } else if (statusRaw === 'pending') {
      type = 'payment_pending';
      title = 'Menunggu Pembayaran';
      body = `Selesaikan pembayaran ${methodLabel} pesanan ${orderId} sebesar ${formattedAmount}.`;
    } else if (statusRaw === 'failed') {
      type = 'payment_failed';
      title = 'Verifikasi Pembayaran Tertunda';
      body = `Pembayaran ${methodLabel} pesanan ${orderId} sebesar ${formattedAmount} belum dapat diverifikasi. Silakan coba lagi.`;
    }

    if (!isFcmReady()) {
      return res.status(200).json({
        ok: false,
        sentViaFcm: false,
        message: 'Firebase Admin SDK belum aktif di server; notifikasi pembayaran tetap tampil lokal.',
      });
    }

    const result = await sendTopicNotification({
      topic: PAYMENT_UPDATES_TOPIC,
      title,
      body,
      data: {
        type,
        paymentStatus: statusRaw,
        modul_asal: 'modul_4',
        orderId,
        paymentCode,
        method: methodRaw,
        amount: String(amount),
        formattedAmount,
        service,
        pickup,
        destination,
        driverName,
        title,
        body,
      },
    });

    if (!result.ok) {
      return res.status(500).json({
        ok: false,
        sentViaFcm: false,
        error: result.error,
      });
    }

    res.json({
      ok: true,
      sentViaFcm: true,
      messageId: result.messageId,
      topic: PAYMENT_UPDATES_TOPIC,
    });
  }));

  app.post('/fcm/driver-found', wrap(async (req, res) => {
    const orderId = str(req.body.orderId) || '#KM-02418';
    const orderNumber = str(req.body.orderNumber) || orderId;
    const driverId = str(req.body.driverId) || '1';
    const driverName = str(req.body.driverName) || 'Budi';
    const service = str(req.body.service) || 'Antar Orang';
    const etaText = str(req.body.etaText) || '3–5 menit';
    const pickup = str(req.body.pickup);
    const destination = str(req.body.destination);

    const title = 'Driver Ditemukan!';
    const body = `${driverName} menerima pesanan ${service} (${orderNumber}) dan akan tiba dalam ${etaText}.`;

    if (!isFcmReady()) {
      return res.status(200).json({
        ok: false,
        sentViaFcm: false,
        message: 'Firebase Admin SDK belum aktif di server; notifikasi tetap tampil lokal.',
      });
    }

    const result = await sendTopicNotification({
      topic: DRIVER_FOUND_TOPIC,
      title,
      body,
      data: {
        type: 'driver_found',
        modul_asal: 'modul_3',
        orderId,
        orderNumber,
        driverId,
        driverName,
        service,
        etaText,
        pickup,
        destination,
        title,
        body,
      },
    });

    if (!result.ok) {
      return res.status(500).json({
        ok: false,
        sentViaFcm: false,
        error: result.error,
      });
    }

    res.json({
      ok: true,
      sentViaFcm: true,
      messageId: result.messageId,
      topic: DRIVER_FOUND_TOPIC,
    });
  }));

  app.post('/fcm/fare-changed', wrap(async (req, res) => {
    const pool = getPool();
    const userId = str(req.body.userId) || 'all';
    const pickup = str(req.body.pickup);
    const destination = str(req.body.destination);
    const service = str(req.body.service) || 'Antar Orang';
    const newFare = Number(req.body.newFare);
    const oldFareRaw = req.body.oldFare;
    const oldFare =
      oldFareRaw !== undefined && oldFareRaw !== null && oldFareRaw !== ''
        ? Number(oldFareRaw)
        : null;
    const distanceNum = Number(req.body.distanceKm);
    const distanceKm = Number.isFinite(distanceNum) && distanceNum > 0 ? distanceNum : 1.0;

    if (!pickup || !destination || !Number.isFinite(newFare) || newFare <= 0) {
      return res.status(400).json({
        message: 'pickup, destination, dan newFare wajib valid.',
      });
    }

    const distanceLabel = distanceKm.toFixed(1).replace('.', ',');
    const title = 'Estimasi tarif berubah';
    const hasOldFare =
      oldFare !== null && Number.isFinite(oldFare) && oldFare > 0 && oldFare !== newFare;
    const body = hasOldFare
      ? `Rute ${pickup} → ${destination} (${distanceLabel} km): tarif ${service} berubah dari ${formatRupiah(oldFare)} menjadi ${formatRupiah(newFare)}.`
      : `Rute ${pickup} → ${destination} (${distanceLabel} km): estimasi tarif ${service} menjadi ${formatRupiah(newFare)}.`;
    const notifId = `fare-${Date.now()}`;

    const [[{ minOrder }]] = await pool.execute(
      'SELECT COALESCE(MIN(sort_order), 0) AS minOrder FROM notifications'
    );
    await pool.execute(
      `INSERT INTO notifications
        (id, user_id, modul_asal, title, body, time_label, type, order_id, is_read, sort_order)
       VALUES (?, ?, 'modul_2', ?, ?, 'Baru saja', 'fareEstimateChanged', '', 0, ?)
       ON DUPLICATE KEY UPDATE
        title = VALUES(title),
        body = VALUES(body),
        time_label = VALUES(time_label)`,
      [notifId, userId, title, body, Number(minOrder) - 1]
    );

    if (!isFcmReady()) {
      return res.json({
        ok: true,
        sentViaFcm: false,
        notifId,
        title,
        body,
        topic: FARE_UPDATES_TOPIC,
        message: 'Notifikasi disimpan tanpa FCM karena Firebase Admin SDK belum aktif di server.',
      });
    }

    const result = await sendTopicNotification({
      topic: FARE_UPDATES_TOPIC,
      title,
      body,
      data: {
        notifId,
        type: 'fareEstimateChanged',
        modul_asal: 'modul_2',
        pickup,
        destination,
        oldFare: hasOldFare ? String(Math.round(oldFare)) : '',
        newFare: String(Math.round(newFare)),
        distanceKm: String(distanceKm),
        service,
        title,
        body,
      },
    });

    if (!result.ok) {
      return res.json({
        ok: true,
        sentViaFcm: false,
        notifId,
        title,
        body,
        topic: FARE_UPDATES_TOPIC,
        error: result.error,
      });
    }

    res.json({
      ok: true,
      sentViaFcm: true,
      notifId,
      title,
      body,
      messageId: result.messageId,
      topic: FARE_UPDATES_TOPIC,
    });
  }));
}

module.exports = {
  initOrderTrackingTables,
  registerOrderTrackingRoutes,
};
