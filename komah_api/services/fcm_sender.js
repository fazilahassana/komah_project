const fs = require('fs');
const path = require('path');

let appMod = null;
let messagingMod = null;
try {
  appMod = require('firebase-admin/app');
  messagingMod = require('firebase-admin/messaging');
} catch (_) {
  appMod = null;
  messagingMod = null;
}

const DEFAULT_KEY_PATH = path.join(__dirname, '..', 'firebase-service-account.json');
let initialized = false;
let initAttempted = false;

function ensureFirebaseAdmin() {
  if (initAttempted) return initialized;
  initAttempted = true;
  if (!appMod || !messagingMod) return false;
  try {
    if (appMod.getApps().length > 0) {
      initialized = true;
      return true;
    }
    let serviceAccount = null;
    const inlineJson = (process.env.FIREBASE_SERVICE_ACCOUNT_JSON || '').trim();
    const inlineB64 = (process.env.FIREBASE_SERVICE_ACCOUNT_BASE64 || '').trim();
    if (inlineJson) {
      serviceAccount = JSON.parse(inlineJson);
    } else if (inlineB64) {
      serviceAccount = JSON.parse(Buffer.from(inlineB64, 'base64').toString('utf8'));
    } else {
      const keyPath = process.env.GOOGLE_APPLICATION_CREDENTIALS || DEFAULT_KEY_PATH;
      if (!fs.existsSync(keyPath)) {
        return false;
      }
      serviceAccount = JSON.parse(fs.readFileSync(keyPath, 'utf8'));
    }
    appMod.initializeApp({
      credential: appMod.cert(serviceAccount),
    });
    initialized = true;
    return true;
  } catch (err) {
    console.error('Gagal inisialisasi Firebase Admin SDK:', err.message);
    return false;
  }
}

function isFcmReady() {
  return ensureFirebaseAdmin();
}

function formatRupiah(amount) {
  const value = Math.round(Number(amount) || 0);
  const digits = String(value);
  let out = '';
  for (let i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 === 0) out += '.';
    out += digits[i];
  }
  return `Rp${out}`;
}

async function sendTopicNotification({ topic, title, body, data = {} }) {
  if (!ensureFirebaseAdmin()) {
    return {
      ok: false,
      error: 'Firebase Admin SDK belum siap atau file key tidak ditemukan.',
    };
  }
  const stringData = {};
  for (const [k, v] of Object.entries(data)) {
    if (v !== undefined && v !== null) {
      stringData[String(k)] = String(v);
    }
  }
  try {
    const messageId = await messagingMod.getMessaging().send({
      topic,
      notification: { title, body },
      data: stringData,
      android: {
        priority: 'high',
        notification: {
          channelId: 'komah_fcm_sound_channel',
          sound: 'default',
          visibility: 'public',
          clickAction: 'FLUTTER_NOTIFICATION_CLICK',
        },
      },
    });
    return { ok: true, messageId };
  } catch (err) {
    return { ok: false, error: err.message || 'Gagal mengirim pesan FCM.' };
  }
}

module.exports = {
  isFcmReady,
  formatRupiah,
  sendTopicNotification,
};
