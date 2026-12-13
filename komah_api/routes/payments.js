const {
  isFcmReady,
  formatRupiah,
  sendTopicNotification,
} = require('../services/fcm_sender');

const str = (v) => (typeof v === 'string' ? v.trim() : '');

const ALLOWED_PAYMENT_METHODS = ['qris', 'cash'];
const ALLOWED_PAYMENT_STATUSES = ['pending', 'verifying', 'verified', 'failed'];
const PAYMENT_UPDATES_TOPIC = 'komah_payment_updates';

function buildPaymentNotificationMeta({ orderId, method, amount, status }) {
  const methodLabel = String(method || '').toLowerCase() === 'cash' ? 'Cash' : 'QRIS';
  const formattedAmount = formatRupiah(amount);
  if (status === 'verifying') {
    return {
      type: 'payment_verifying',
      title: 'Pembayaran Sedang Diverifikasi',
      body: `Pembayaran ${methodLabel} pesanan ${orderId} sebesar ${formattedAmount} sedang diverifikasi.`,
    };
  }
  if (status === 'pending') {
    return {
      type: 'payment_pending',
      title: 'Menunggu Pembayaran',
      body: `Selesaikan pembayaran ${methodLabel} pesanan ${orderId} sebesar ${formattedAmount}.`,
    };
  }
  if (status === 'failed') {
    return {
      type: 'payment_failed',
      title: 'Verifikasi Pembayaran Tertunda',
      body: `Pembayaran ${methodLabel} pesanan ${orderId} sebesar ${formattedAmount} belum dapat diverifikasi. Silakan coba lagi.`,
    };
  }
  return {
    type: 'payment_verified',
    title: 'Pembayaran Berhasil!',
    body: `Pembayaran ${methodLabel} pesanan ${orderId} sebesar ${formattedAmount} telah dikonfirmasi (Lunas).`,
  };
}

async function recordAndPushPaymentNotification(pool, paymentRow) {
  const meta = buildPaymentNotificationMeta({
    orderId: paymentRow.order_id,
    method: paymentRow.method,
    amount: paymentRow.amount,
    status: paymentRow.status,
  });
  const notifId = `m4-pay-${paymentRow.payment_code}-${paymentRow.status}-${Date.now()}`;
  try {
    const [[{ minOrder }]] = await pool.query(
      'SELECT COALESCE(MIN(sort_order), 0) AS minOrder FROM notifications'
    );
    await pool.execute(
      `INSERT INTO notifications
        (id, user_id, modul_asal, title, body, time_label, type, order_id, is_read, sort_order)
       VALUES (?, ?, 'modul_4', ?, ?, 'Baru saja', ?, ?, 0, ?)`,
      [
        notifId,
        paymentRow.user_id || 'all',
        meta.title,
        meta.body,
        meta.type,
        paymentRow.order_id,
        Number(minOrder) - 1,
      ]
    );
  } catch (_) {}

  if (isFcmReady()) {
    sendTopicNotification({
      topic: PAYMENT_UPDATES_TOPIC,
      title: meta.title,
      body: meta.body,
      data: {
        notifId,
        type: meta.type,
        paymentStatus: paymentRow.status,
        modul_asal: 'modul_4',
        orderId: paymentRow.order_id,
        paymentCode: paymentRow.payment_code,
        method: paymentRow.method,
        amount: String(paymentRow.amount),
        title: meta.title,
        body: meta.body,
      },
    }).catch(() => {});
  }
}

function toPaymentJson(r) {
  return {
    id: Number(r.id),
    paymentCode: r.payment_code,
    orderId: r.order_id,
    userId: r.user_id,
    method: r.method,
    amount: Number(r.amount),
    status: r.status,
    createdAt: r.created_at,
  };
}

async function initPaymentsTable(pool) {
  await pool.query(`
    CREATE TABLE IF NOT EXISTS payments (
      id           INT AUTO_INCREMENT PRIMARY KEY,
      payment_code VARCHAR(32)  NOT NULL UNIQUE,
      order_id     VARCHAR(50)  NOT NULL UNIQUE,
      user_id      VARCHAR(100) NOT NULL,
      method       VARCHAR(20)  NOT NULL,
      amount       INT          NOT NULL,
      status       VARCHAR(20)  NOT NULL DEFAULT 'verified',
      has_proof    TINYINT(1)   NOT NULL DEFAULT 0,
      created_at   VARCHAR(40)  NOT NULL,
      INDEX idx_pay_user (user_id)
    ) CHARACTER SET utf8mb4
  `);
}

function registerPaymentRoutes(app, getPool, wrap) {
  // ── GET /payments?userId=... : daftar pembayaran user ──
  app.get('/payments', wrap(async (req, res) => {
    const pool = getPool();
    const userId = str(req.query.userId);
    const [rows] = userId
      ? await pool.execute(
          'SELECT * FROM payments WHERE user_id = ? ORDER BY id DESC',
          [userId]
        )
      : await pool.execute('SELECT * FROM payments ORDER BY id DESC');
    res.json(rows.map(toPaymentJson));
  }));

  // ── GET /payments/:orderId : cek status pembayaran satu pesanan ──
  app.get('/payments/:orderId', wrap(async (req, res) => {
    const pool = getPool();
    const orderId = decodeURIComponent(req.params.orderId);
    const [rows] = await pool.execute(
      'SELECT * FROM payments WHERE order_id = ?',
      [orderId]
    );
    if (rows.length === 0) {
      return res.status(404).json({ message: 'Pembayaran belum ditemukan.' });
    }
    res.json(toPaymentJson(rows[0]));
  }));

  // ── POST /payments : konfirmasi pembayaran pesanan (QRIS atau Cash) ──
  app.post('/payments', wrap(async (req, res) => {
    const pool = getPool();
    const userId = str(req.body.userId) || 'guest';
    const orderId = str(req.body.orderId);
    const method = str(req.body.method).toLowerCase();
    const amount = Number(req.body.amount);

    if (!orderId) {
      return res.status(400).json({ message: 'ID pesanan wajib diisi.' });
    }
    if (!ALLOWED_PAYMENT_METHODS.includes(method)) {
      return res.status(400).json({ message: 'Metode pembayaran tidak dikenal.' });
    }
    if (!Number.isInteger(amount) || amount <= 0) {
      return res.status(400).json({ message: 'Total pembayaran tidak valid.' });
    }

    const conn = await pool.getConnection();
    try {
      await conn.beginTransaction();

      const [existing] = await conn.execute(
        'SELECT * FROM payments WHERE order_id = ?',
        [orderId]
      );
      if (existing.length > 0) {
        await conn.commit();
        return res.status(200).json({
          alreadyPaid: true,
          payment: toPaymentJson(existing[0]),
        });
      }

      const now = new Date().toISOString();
      const tmpPayCode = `INV-TMP-${Date.now()}-${Math.floor(Math.random() * 1000)}`;
      const [payRes] = await conn.execute(
        `INSERT INTO payments
          (payment_code, order_id, user_id, method, amount, status, has_proof, created_at)
         VALUES (?, ?, ?, ?, ?, 'verified', 0, ?)`,
        [tmpPayCode, orderId, userId, method, amount, now]
      );
      const finalPayCode = 'INV-' + String(payRes.insertId).padStart(5, '0');
      await conn.execute(
        'UPDATE payments SET payment_code = ? WHERE id = ?',
        [finalPayCode, payRes.insertId]
      );

      const [payRows] = await conn.execute(
        'SELECT * FROM payments WHERE id = ?',
        [payRes.insertId]
      );
      await conn.commit();

      recordAndPushPaymentNotification(pool, payRows[0]).catch(() => {});

      res.status(201).json({
        alreadyPaid: false,
        payment: toPaymentJson(payRows[0]),
      });
    } catch (e) {
      await conn.rollback();
      throw e;
    } finally {
      conn.release();
    }
  }));

  // ── PATCH /payments/:orderId/status : ubah status pembayaran & kirim FCM otomatis ──
  app.patch('/payments/:orderId/status', wrap(async (req, res) => {
    const pool = getPool();
    const orderId = decodeURIComponent(req.params.orderId);
    const nextStatus = str(req.body.status).toLowerCase();
    if (!ALLOWED_PAYMENT_STATUSES.includes(nextStatus)) {
      return res.status(400).json({ message: 'Status pembayaran tidak valid.' });
    }
    const [existing] = await pool.execute(
      'SELECT * FROM payments WHERE order_id = ?',
      [orderId]
    );
    if (existing.length === 0) {
      return res.status(404).json({ message: 'Pembayaran belum ditemukan.' });
    }
    await pool.execute(
      'UPDATE payments SET status = ? WHERE order_id = ?',
      [nextStatus, orderId]
    );
    const [updated] = await pool.execute(
      'SELECT * FROM payments WHERE order_id = ?',
      [orderId]
    );
    await recordAndPushPaymentNotification(pool, updated[0]);
    res.json(toPaymentJson(updated[0]));
  }));
}

module.exports = {
  initPaymentsTable,
  registerPaymentRoutes,
};
