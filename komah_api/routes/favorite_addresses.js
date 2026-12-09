const str = (v) => (typeof v === 'string' ? v.trim() : '');

// Baris MySQL -> JSON camelCase untuk Flutter FavoriteAddress.
function toFavoriteAddressJson(r) {
  return {
    id: String(r.id),
    userId: r.user_id,
    label: r.label,
    fullAddress: r.full_address,
    detail: r.detail || null,
    latitude: r.latitude !== null && r.latitude !== undefined ? Number(r.latitude) : null,
    longitude: r.longitude !== null && r.longitude !== undefined ? Number(r.longitude) : null,
    isInUse: Boolean(r.is_in_use),
    sortOrder: Number(r.sort_order || 0),
  };
}

// Membuat tabel favorite_addresses dan mengisi data awal jika masih kosong.
async function initFavoriteAddressesTable(pool) {
  await pool.query(`
    CREATE TABLE IF NOT EXISTS favorite_addresses (
      id           VARCHAR(64)  PRIMARY KEY,
      user_id      VARCHAR(100) NOT NULL DEFAULT 'guest',
      label        VARCHAR(50)  NOT NULL,
      full_address VARCHAR(255) NOT NULL,
      detail       VARCHAR(255),
      latitude     DOUBLE,
      longitude    DOUBLE,
      is_in_use    TINYINT(1)   NOT NULL DEFAULT 0,
      sort_order   INT          NOT NULL DEFAULT 0,
      created_at   VARCHAR(40)  NOT NULL,
      INDEX idx_fav_user (user_id)
    ) CHARACTER SET utf8mb4
  `);

  const [[{ cnt }]] = await pool.query('SELECT COUNT(*) AS cnt FROM favorite_addresses');
  if (cnt > 0) return;

  const now = new Date().toISOString();
  const demoUsers = ['yaya@komah.com', '081234567890', 'guest'];
  const seeds = [
    {
      suffix: '1',
      label: 'Kos',
      fullAddress: 'Kos FTI UNAND',
      detail: 'Dekat gerbang lama',
      latitude: -0.9135,
      longitude: 100.4615,
      isInUse: 0,
      sortOrder: 0,
    },
    {
      suffix: '2',
      label: 'Kampus',
      fullAddress: 'Gedung E UNAND',
      detail: null,
      latitude: -0.9142,
      longitude: 100.4590,
      isInUse: 1,
      sortOrder: 1,
    },
    {
      suffix: '3',
      label: 'Kantin',
      fullAddress: 'Kantin Pusat UNAND',
      detail: 'Area kantin utama',
      latitude: -0.9148,
      longitude: 100.4602,
      isInUse: 0,
      sortOrder: 2,
    },
  ];

  for (const userId of demoUsers) {
    const prefix = userId === 'guest' ? 'g' : userId === 'yaya@komah.com' ? 'y' : 'p';
    for (const item of seeds) {
      await pool.execute(
        `INSERT INTO favorite_addresses
          (id, user_id, label, full_address, detail, latitude, longitude, is_in_use, sort_order, created_at)
         VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)`,
        [
          `${prefix}-${item.suffix}`,
          userId,
          item.label,
          item.fullAddress,
          item.detail,
          item.latitude,
          item.longitude,
          item.isInUse,
          item.sortOrder,
          now,
        ]
      );
    }
  }
}

// Daftarkan endpoint CRUD Alamat Favorit ke Express app.
function registerFavoriteAddressRoutes(app, getPool, wrap) {
  // GET /favorite-addresses?userId=...
  app.get('/favorite-addresses', wrap(async (req, res) => {
    const pool = getPool();
    const userId = str(req.query.userId) || 'guest';
    const [rows] = await pool.execute(
      'SELECT * FROM favorite_addresses WHERE user_id = ? ORDER BY sort_order ASC, created_at ASC',
      [userId]
    );
    res.json(rows.map(toFavoriteAddressJson));
  }));

  // POST /favorite-addresses
  app.post('/favorite-addresses', wrap(async (req, res) => {
    const pool = getPool();
    const fullAddress = str(req.body.fullAddress);
    if (!fullAddress) {
      return res.status(400).json({ message: 'Alamat lengkap wajib diisi' });
    }

    const userId = str(req.body.userId) || 'guest';
    const label = str(req.body.label) || 'Lainnya';
    const detail = str(req.body.detail) || null;
    const latitude = req.body.latitude !== undefined && req.body.latitude !== null
      ? Number(req.body.latitude)
      : null;
    const longitude = req.body.longitude !== undefined && req.body.longitude !== null
      ? Number(req.body.longitude)
      : null;
    const id = str(req.body.id) || `fav-${Date.now()}`;
    const now = new Date().toISOString();

    const [[{ maxOrder }]] = await pool.execute(
      'SELECT COALESCE(MAX(sort_order), -1) AS maxOrder FROM favorite_addresses WHERE user_id = ?',
      [userId]
    );
    const sortOrder = Number(maxOrder) + 1;

    await pool.execute(
      `INSERT INTO favorite_addresses
        (id, user_id, label, full_address, detail, latitude, longitude, is_in_use, sort_order, created_at)
       VALUES (?, ?, ?, ?, ?, ?, ?, 0, ?, ?)`,
      [id, userId, label, fullAddress, detail, latitude, longitude, sortOrder, now]
    );

    const [rows] = await pool.execute('SELECT * FROM favorite_addresses WHERE id = ?', [id]);
    res.status(201).json(toFavoriteAddressJson(rows[0]));
  }));

  // PUT /favorite-addresses/:id
  app.put('/favorite-addresses/:id', wrap(async (req, res) => {
    const pool = getPool();
    const [existing] = await pool.execute('SELECT * FROM favorite_addresses WHERE id = ?', [
      req.params.id,
    ]);
    if (existing.length === 0) {
      return res.status(404).json({ message: 'Alamat favorit tidak ditemukan.' });
    }

    const fullAddress = str(req.body.fullAddress);
    if (!fullAddress) {
      return res.status(400).json({ message: 'Alamat lengkap wajib diisi' });
    }

    const label = str(req.body.label) || existing[0].label;
    const detail = str(req.body.detail) || null;
    const latitude = req.body.latitude !== undefined && req.body.latitude !== null
      ? Number(req.body.latitude)
      : existing[0].latitude;
    const longitude = req.body.longitude !== undefined && req.body.longitude !== null
      ? Number(req.body.longitude)
      : existing[0].longitude;

    await pool.execute(
      `UPDATE favorite_addresses
       SET label = ?, full_address = ?, detail = ?, latitude = ?, longitude = ?
       WHERE id = ?`,
      [label, fullAddress, detail, latitude, longitude, req.params.id]
    );

    const [rows] = await pool.execute('SELECT * FROM favorite_addresses WHERE id = ?', [
      req.params.id,
    ]);
    res.json(toFavoriteAddressJson(rows[0]));
  }));

  // DELETE /favorite-addresses/:id
  app.delete('/favorite-addresses/:id', wrap(async (req, res) => {
    const pool = getPool();
    const [existing] = await pool.execute('SELECT * FROM favorite_addresses WHERE id = ?', [
      req.params.id,
    ]);
    if (existing.length === 0) {
      return res.status(404).json({ message: 'Alamat favorit tidak ditemukan.' });
    }
    if (existing[0].is_in_use) {
      return res.status(409).json({
        message: 'Alamat ini sedang dipakai pada pesanan yang berjalan, jadi belum bisa dihapus.',
      });
    }

    await pool.execute('DELETE FROM favorite_addresses WHERE id = ?', [req.params.id]);
    res.json({ deleted: true, id: req.params.id });
  }));

  // POST /favorite-addresses/restore (dipakai untuk aksi Urungkan setelah hapus)
  app.post('/favorite-addresses/restore', wrap(async (req, res) => {
    const pool = getPool();
    const fullAddress = str(req.body.fullAddress);
    const id = str(req.body.id);
    if (!id || !fullAddress) {
      return res.status(400).json({ message: 'Data pemulihan alamat tidak lengkap.' });
    }

    const userId = str(req.body.userId) || 'guest';
    const label = str(req.body.label) || 'Lainnya';
    const detail = str(req.body.detail) || null;
    const latitude = req.body.latitude !== undefined && req.body.latitude !== null
      ? Number(req.body.latitude)
      : null;
    const longitude = req.body.longitude !== undefined && req.body.longitude !== null
      ? Number(req.body.longitude)
      : null;
    const isInUse = req.body.isInUse ? 1 : 0;
    const sortOrder = Number.isFinite(Number(req.body.sortOrder)) ? Number(req.body.sortOrder) : 0;
    const now = new Date().toISOString();

    await pool.execute(
      `INSERT INTO favorite_addresses
        (id, user_id, label, full_address, detail, latitude, longitude, is_in_use, sort_order, created_at)
       VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
       ON DUPLICATE KEY UPDATE
        label = VALUES(label),
        full_address = VALUES(full_address),
        detail = VALUES(detail),
        latitude = VALUES(latitude),
        longitude = VALUES(longitude),
        sort_order = VALUES(sort_order)`,
      [id, userId, label, fullAddress, detail, latitude, longitude, isInUse, sortOrder, now]
    );

    const [rows] = await pool.execute('SELECT * FROM favorite_addresses WHERE id = ?', [id]);
    res.status(201).json(toFavoriteAddressJson(rows[0]));
  }));
}

module.exports = {
  initFavoriteAddressesTable,
  registerFavoriteAddressRoutes,
};
