const { execFile } = require('child_process');

const str = (v) => (typeof v === 'string' ? v.trim() : '');

let cachedHostLoc = null;
let cachedHostLocAt = 0;

// Membaca koordinat Wi-Fi / GPS asli perangkat Windows (dipakai fallback emulator).
function readWindowsLocation() {
  return new Promise((resolve) => {
    if (process.platform !== 'win32') return resolve(null);
    const now = Date.now();
    if (cachedHostLoc && now - cachedHostLocAt < 30000) {
      return resolve(cachedHostLoc);
    }
    const script =
      'Add-Type -AssemblyName System.Device; ' +
      '$w = New-Object System.Device.Location.GeoCoordinateWatcher; ' +
      '$w.Start(); ' +
      'for ($i = 0; $i -lt 15; $i++) { ' +
      '  if ($w.Status -eq "Ready" -and -not [double]::IsNaN($w.Position.Location.Latitude)) { break }; ' +
      '  Start-Sleep -Milliseconds 300 ' +
      '}; ' +
      '$l = $w.Position.Location; ' +
      'if (-not [double]::IsNaN($l.Latitude) -and -not [double]::IsNaN($l.Longitude)) { ' +
      '  Write-Output "$($l.Latitude)|$($l.Longitude)|$($l.HorizontalAccuracy)" ' +
      '}; ' +
      '$w.Stop()';
    execFile(
      'powershell.exe',
      ['-NoProfile', '-NonInteractive', '-Command', script],
      { timeout: 6500 },
      (err, stdout) => {
        if (err || !stdout) return resolve(null);
        const parts = stdout.trim().split('|');
        const latitude = Number(String(parts[0] || '').replace(',', '.'));
        const longitude = Number(String(parts[1] || '').replace(',', '.'));
        const accuracy = Number(String(parts[2] || '').replace(',', '.'));
        if (!Number.isFinite(latitude) || !Number.isFinite(longitude)) {
          return resolve(null);
        }
        const loc = {
          latitude,
          longitude,
          accuracy: Number.isFinite(accuracy) ? accuracy : null,
          source: 'host_wifi_gps',
        };
        cachedHostLoc = loc;
        cachedHostLocAt = Date.now();
        resolve(loc);
      }
    );
  });
}

// Baris MySQL -> JSON camelCase untuk CampusSpot.
function toCampusSpotJson(r, extra = {}) {
  return {
    id: r.id,
    name: r.name,
    subtitle: r.subtitle,
    category: r.category,
    distanceKm: Number(r.distance_km),
    latitude: extra.latitude !== undefined ? extra.latitude : null,
    longitude: extra.longitude !== undefined ? extra.longitude : null,
    source: extra.source || 'campus_spot',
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

// Membuat tabel campus_spots & campus_spot_selections lalu isi seed jika kosong.
async function initCampusSpotsTables(pool) {
  await pool.query(`
    CREATE TABLE IF NOT EXISTS campus_spots (
      id          VARCHAR(32)  PRIMARY KEY,
      name        VARCHAR(120) NOT NULL,
      subtitle    VARCHAR(255) NOT NULL,
      category    VARCHAR(30)  NOT NULL,
      distance_km DOUBLE       NOT NULL,
      sort_order  INT          NOT NULL DEFAULT 0
    ) CHARACTER SET utf8mb4
  `);

  await pool.query(`
    CREATE TABLE IF NOT EXISTS campus_spot_selections (
      user_id               VARCHAR(100) PRIMARY KEY,
      pickup_spot_id        VARCHAR(64),
      pickup_name           VARCHAR(255),
      pickup_subtitle       VARCHAR(255),
      pickup_latitude       DOUBLE,
      pickup_longitude      DOUBLE,
      pickup_source         VARCHAR(30),
      destination_spot_id   VARCHAR(64),
      destination_name      VARCHAR(255),
      destination_subtitle  VARCHAR(255),
      destination_latitude  DOUBLE,
      destination_longitude DOUBLE,
      destination_source    VARCHAR(30),
      updated_at            VARCHAR(40)  NOT NULL
    ) CHARACTER SET utf8mb4
  `);

  const migrations = [
    ['pickup_name', 'VARCHAR(255)'],
    ['pickup_subtitle', 'VARCHAR(255)'],
    ['pickup_latitude', 'DOUBLE'],
    ['pickup_longitude', 'DOUBLE'],
    ['pickup_source', 'VARCHAR(30)'],
    ['destination_name', 'VARCHAR(255)'],
    ['destination_subtitle', 'VARCHAR(255)'],
    ['destination_latitude', 'DOUBLE'],
    ['destination_longitude', 'DOUBLE'],
    ['destination_source', 'VARCHAR(30)'],
  ];
  for (const [colName, colDef] of migrations) {
    await ensureColumn(pool, 'campus_spot_selections', colName, colDef);
  }

  const [[{ cnt }]] = await pool.query('SELECT COUNT(*) AS cnt FROM campus_spots');
  if (cnt > 0) return;

  await pool.execute(
    `INSERT INTO campus_spots (id, name, subtitle, category, distance_km, sort_order) VALUES
      ('spot-fti', 'Fakultas Teknologi Informasi', 'Gedung FTI – Kampus Limau Manis', 'fakultas', 0.6, 0),
      ('spot-ft', 'Fakultas Teknik', 'Gedung Teknik – Kampus Limau Manis', 'fakultas', 0.8, 1),
      ('spot-fe', 'Fakultas Ekonomi', 'Gedung Ekonomi – Kampus Limau Manis', 'fakultas', 1.0, 2),
      ('spot-fh', 'Fakultas Hukum', 'Gedung Hukum – Kampus Limau Manis', 'fakultas', 1.1, 3),
      ('spot-perpus', 'Perpustakaan Pusat', 'Gedung Perpustakaan – UNAND', 'perpustakaan', 0.9, 4),
      ('spot-kantin-pusat', 'Kantin Pusat', 'Area Kantin – UNAND', 'kantin', 0.7, 5),
      ('spot-kantin-fti', 'Kantin FTI', 'Dekat Gedung FTI – Kampus Limau Manis', 'kantin', 0.6, 6),
      ('spot-gerbang-utama', 'Gerbang Utama UNAND', 'Jl. Limau Manis', 'gerbang', 1.2, 7),
      ('spot-gerbang-belakang', 'Gerbang Belakang UNAND', 'Kampus Limau Manis', 'gerbang', 1.5, 8)`
  );
}

async function resolveSelectedSpot(pool, { spotId, name, subtitle, latitude, longitude, source, fallbackId }) {
  const latNum = latitude !== null && latitude !== undefined ? Number(latitude) : null;
  const lngNum = longitude !== null && longitude !== undefined ? Number(longitude) : null;

  if (spotId) {
    const [rows] = await pool.execute('SELECT * FROM campus_spots WHERE id = ?', [spotId]);
    if (rows.length > 0) {
      return toCampusSpotJson(rows[0], {
        latitude: latNum,
        longitude: lngNum,
        source: source || 'campus_spot',
      });
    }
  }

  if (name) {
    return {
      id: spotId || fallbackId,
      name,
      subtitle: subtitle || '',
      category: 'gerbang',
      distanceKm: 0.0,
      latitude: latNum,
      longitude: lngNum,
      source: source || 'map_pin',
    };
  }

  return null;
}

// Mengambil objek pickupSpot & destinationSpot milik pengguna.
async function getUserSelection(pool, userId) {
  const [rows] = await pool.execute('SELECT * FROM campus_spot_selections WHERE user_id = ?', [
    userId,
  ]);
  if (rows.length === 0) {
    return { pickupSpot: null, destinationSpot: null };
  }

  const row = rows[0];
  const pickupSpot = await resolveSelectedSpot(pool, {
    spotId: row.pickup_spot_id,
    name: row.pickup_name,
    subtitle: row.pickup_subtitle,
    latitude: row.pickup_latitude,
    longitude: row.pickup_longitude,
    source: row.pickup_source,
    fallbackId: 'custom-pickup',
  });
  const destinationSpot = await resolveSelectedSpot(pool, {
    spotId: row.destination_spot_id,
    name: row.destination_name,
    subtitle: row.destination_subtitle,
    latitude: row.destination_latitude,
    longitude: row.destination_longitude,
    source: row.destination_source,
    fallbackId: 'custom-destination',
  });

  return { pickupSpot, destinationSpot };
}

// Daftarkan endpoint Titik Populer Kampus, GPS & Pin Maps ke Express app.
function registerCampusSpotRoutes(app, getPool, wrap) {
  // GET /campus-spots?category=...&q=...
  app.get('/campus-spots', wrap(async (req, res) => {
    const pool = getPool();
    const category = str(req.query.category).toLowerCase();
    const q = str(req.query.q).toLowerCase();

    const conditions = [];
    const params = [];
    if (category && ['fakultas', 'perpustakaan', 'kantin', 'gerbang'].includes(category)) {
      conditions.push('category = ?');
      params.push(category);
    }
    if (q) {
      conditions.push('(LOWER(name) LIKE ? OR LOWER(subtitle) LIKE ? OR LOWER(category) LIKE ?)');
      const like = `%${q}%`;
      params.push(like, like, like);
    }

    const where = conditions.length > 0 ? `WHERE ${conditions.join(' AND ')}` : '';
    const [rows] = await pool.execute(
      `SELECT * FROM campus_spots ${where} ORDER BY sort_order ASC`,
      params
    );
    res.json(rows.map((r) => toCampusSpotJson(r)));
  }));

  // GET /campus-spots/selection?userId=...
  app.get('/campus-spots/selection', wrap(async (req, res) => {
    const pool = getPool();
    const userId = str(req.query.userId) || 'guest';
    res.json(await getUserSelection(pool, userId));
  }));

  // POST /campus-spots/selection (mendukung titik populer kampus, GPS, dan pin Maps)
  app.post('/campus-spots/selection', wrap(async (req, res) => {
    const pool = getPool();
    const userId = str(req.body.userId) || 'guest';
    const role = str(req.body.role);

    if (role !== 'pickup' && role !== 'destination') {
      return res.status(400).json({ message: 'role (pickup/destination) wajib valid.' });
    }

    let spotId = str(req.body.spotId);
    let name = str(req.body.name);
    let subtitle = str(req.body.subtitle);
    const latitude = req.body.latitude !== undefined && req.body.latitude !== null
      ? Number(req.body.latitude)
      : null;
    const longitude = req.body.longitude !== undefined && req.body.longitude !== null
      ? Number(req.body.longitude)
      : null;
    const rawSource = str(req.body.source);

    let resolvedSource = rawSource === 'gps' ? 'gps' : 'map_pin';

    if (spotId) {
      const [spotRows] = await pool.execute('SELECT * FROM campus_spots WHERE id = ?', [spotId]);
      if (spotRows.length > 0) {
        name = spotRows[0].name;
        subtitle = spotRows[0].subtitle;
        resolvedSource = 'campus_spot';
      }
    }

    if (!name) {
      return res.status(400).json({ message: 'Nama lokasi atau spotId wajib diisi.' });
    }
    if (!spotId) {
      spotId = `${resolvedSource}-${Date.now()}`;
    }

    const now = new Date().toISOString();
    if (role === 'pickup') {
      await pool.execute(
        `INSERT INTO campus_spot_selections
          (user_id, pickup_spot_id, pickup_name, pickup_subtitle, pickup_latitude, pickup_longitude, pickup_source, updated_at)
         VALUES (?, ?, ?, ?, ?, ?, ?, ?)
         ON DUPLICATE KEY UPDATE
          pickup_spot_id = VALUES(pickup_spot_id),
          pickup_name = VALUES(pickup_name),
          pickup_subtitle = VALUES(pickup_subtitle),
          pickup_latitude = VALUES(pickup_latitude),
          pickup_longitude = VALUES(pickup_longitude),
          pickup_source = VALUES(pickup_source),
          updated_at = VALUES(updated_at)`,
        [userId, spotId, name, subtitle || null, latitude, longitude, resolvedSource, now]
      );
    } else {
      await pool.execute(
        `INSERT INTO campus_spot_selections
          (user_id, destination_spot_id, destination_name, destination_subtitle, destination_latitude, destination_longitude, destination_source, updated_at)
         VALUES (?, ?, ?, ?, ?, ?, ?, ?)
         ON DUPLICATE KEY UPDATE
          destination_spot_id = VALUES(destination_spot_id),
          destination_name = VALUES(destination_name),
          destination_subtitle = VALUES(destination_subtitle),
          destination_latitude = VALUES(destination_latitude),
          destination_longitude = VALUES(destination_longitude),
          destination_source = VALUES(destination_source),
          updated_at = VALUES(updated_at)`,
        [userId, spotId, name, subtitle || null, latitude, longitude, resolvedSource, now]
      );
    }

    res.json(await getUserSelection(pool, userId));
  }));

  // GET /host-location : lokasi Wi-Fi / GPS laptop host agar emulator mengikuti lokasi asli pengguna
  app.get('/host-location', wrap(async (req, res) => {
    const loc = await readWindowsLocation();
    if (!loc) {
      return res.status(404).json({ message: 'Lokasi host tidak tersedia.' });
    }
    res.json(loc);
  }));
}

module.exports = {
  initCampusSpotsTables,
  registerCampusSpotRoutes,
};
