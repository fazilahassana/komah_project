const str = (v) => (typeof v === 'string' ? v.trim() : '');

const ALLOWED_PAYMENT_METHODS = ['qris', 'cash'];

function toPaymentJson(r) {
  return {
    id: Number(r.id),
    paymentCode: r.payment_code,
    orderId: r.order_id,
    userId: r.user_id,
    method: r.method,
    channel: r.channel || (r.method === 'cash' ? 'Tunai' : 'QRIS'),
    amount: Number(r.amount),
    paidAmount: Number(r.paid_amount || r.amount),
    changeAmount: Number(r.change_amount || 0),
    referenceCode: r.reference_code || null,
    hasProof: Boolean(r.has_proof) || Boolean(r.proof_image),
    proofImage: r.proof_image || null,
    status: r.status,
    isActive: r.is_active === undefined ? true : Boolean(r.is_active),
    createdAt: r.created_at,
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

async function initPaymentsTable(pool) {
  await pool.query(`
    CREATE TABLE IF NOT EXISTS payments (
      id             INT AUTO_INCREMENT PRIMARY KEY,
      payment_code   VARCHAR(32)  NOT NULL UNIQUE,
      order_id       VARCHAR(50)  NOT NULL UNIQUE,
      user_id        VARCHAR(100) NOT NULL,
      method         VARCHAR(20)  NOT NULL,
      channel        VARCHAR(60)  NOT NULL DEFAULT 'QRIS',
      amount         INT          NOT NULL,
      paid_amount    INT          NOT NULL DEFAULT 0,
      change_amount  INT          NOT NULL DEFAULT 0,
      reference_code VARCHAR(120) NULL,
      status         VARCHAR(20)  NOT NULL DEFAULT 'verified',
      has_proof      TINYINT(1)   NOT NULL DEFAULT 0,
      proof_image    MEDIUMTEXT   NULL,
      is_active      TINYINT(1)   NOT NULL DEFAULT 1,
      created_at     VARCHAR(40)  NOT NULL,
      INDEX idx_pay_user (user_id)
    ) CHARACTER SET utf8mb4
  `);

  await ensureColumn(pool, 'payments', 'channel', "VARCHAR(60) NOT NULL DEFAULT 'QRIS'");
  await ensureColumn(pool, 'payments', 'paid_amount', 'INT NOT NULL DEFAULT 0');
  await ensureColumn(pool, 'payments', 'change_amount', 'INT NOT NULL DEFAULT 0');
  await ensureColumn(pool, 'payments', 'reference_code', 'VARCHAR(120) NULL');
  await ensureColumn(pool, 'payments', 'proof_image', 'MEDIUMTEXT NULL');
  await ensureColumn(pool, 'payments', 'is_active', 'TINYINT(1) NOT NULL DEFAULT 1');
}

function registerPaymentRoutes(app, getPool, wrap) {
  // ── GET /payments?userId=... : daftar pembayaran aktif user (NFR-05) ──
  app.get('/payments', wrap(async (req, res) => {
    const pool = getPool();
    const userId = str(req.query.userId);
    const [rows] = userId
      ? await pool.execute(
          'SELECT * FROM payments WHERE user_id = ? AND is_active = 1 ORDER BY id DESC',
          [userId]
        )
      : await pool.execute(
          'SELECT * FROM payments WHERE is_active = 1 ORDER BY id DESC'
        );
    res.json(rows.map(toPaymentJson));
  }));

  // ── GET /payments/:orderId : cek status pembayaran satu pesanan ──
  app.get('/payments/:orderId', wrap(async (req, res) => {
    const pool = getPool();
    const orderId = decodeURIComponent(req.params.orderId);
    const [rows] = await pool.execute(
      'SELECT * FROM payments WHERE order_id = ? AND is_active = 1',
      [orderId]
    );
    if (rows.length === 0) {
      return res.status(404).json({ message: 'Pembayaran belum ditemukan.' });
    }
    res.json(toPaymentJson(rows[0]));
  }));

  // ── POST /payments : konfirmasi pembayaran pesanan (QRIS via E-Wallet/Bank atau Cash) ──
  app.post('/payments', wrap(async (req, res) => {
    const pool = getPool();
    const userId = str(req.body.userId) || 'guest';
    const orderId = str(req.body.orderId);
    const method = str(req.body.method).toLowerCase();
    const channel = str(req.body.channel) || (method === 'cash' ? 'Tunai' : 'QRIS');
    const amount = Number(req.body.amount);
    const rawPaid = Number(req.body.paidAmount);
    const paidAmount =
      Number.isInteger(rawPaid) && rawPaid >= amount ? rawPaid : amount;
    const changeAmount = Math.max(0, paidAmount - amount);
    const referenceCode = str(req.body.referenceCode) || null;
    const proofImage = str(req.body.proofImage) || null;
    const hasProof = proofImage ? 1 : 0;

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
          (payment_code, order_id, user_id, method, channel, amount,
           paid_amount, change_amount, reference_code, status, has_proof, proof_image, is_active, created_at)
         VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, 'verified', ?, ?, 1, ?)`,
        [
          tmpPayCode,
          orderId,
          userId,
          method,
          channel,
          amount,
          paidAmount,
          changeAmount,
          referenceCode,
          hasProof,
          proofImage,
          now,
        ]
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

  // ── PATCH /payments/:paymentCode/archive : soft delete / nonaktifkan riwayat (NFR-05) ──
  app.patch('/payments/:paymentCode/archive', wrap(async (req, res) => {
    const pool = getPool();
    const paymentCode = decodeURIComponent(req.params.paymentCode);
    const [rows] = await pool.execute(
      'SELECT * FROM payments WHERE payment_code = ?',
      [paymentCode]
    );
    if (rows.length === 0) {
      return res.status(404).json({ message: 'Transaksi tidak ditemukan.' });
    }
    await pool.execute(
      'UPDATE payments SET is_active = 0 WHERE payment_code = ?',
      [paymentCode]
    );
    res.json({ ok: true, paymentCode });
  }));
}

module.exports = {
  initPaymentsTable,
  registerPaymentRoutes,
};
