const admin = require('firebase-admin');
const fs = require('fs');
const path = require('path');

let messaging = null;

function initFirebase() {
  const serviceAccountPath = process.env.FIREBASE_SERVICE_ACCOUNT || './firebase-service-account.json';
  const resolvedPath = path.resolve(__dirname, serviceAccountPath);

  if (!fs.existsSync(resolvedPath)) {
    console.warn('Firebase service account not found at', resolvedPath);
    console.warn('Push notifications will be disabled. Place your firebase-service-account.json file there to enable.');
    return;
  }

  try {
    const serviceAccount = require(resolvedPath);
    admin.initializeApp({
      credential: admin.credential.cert(serviceAccount),
    });
    messaging = admin.messaging();
    console.log('Firebase initialized successfully');
  } catch (err) {
    console.error('Firebase init failed:', err.message);
  }
}

async function sendToTokens(tokens, title, body, data = {}) {
  if (!messaging || tokens.length === 0) return { success: 0, failure: 0 };

  const message = {
    notification: { title, body },
    data: { ...data, click_action: 'FLUTTER_NOTIFICATION_CLICK' },
    android: {
      notification: {
        channelId: 'elite_notifications',
        color: '#1B3A2D',
        sound: 'default',
      },
    },
    apns: {
      payload: { aps: { sound: 'default', badge: 1 } },
    },
  };

  let success = 0;
  let failure = 0;
  const invalidTokens = [];

  const batchSize = 500;
  for (let i = 0; i < tokens.length; i += batchSize) {
    const batch = tokens.slice(i, i + batchSize);
    const response = await messaging.sendEachForMulticast({
      ...message,
      tokens: batch,
    });
    success += response.successCount;
    failure += response.failureCount;

    response.responses.forEach((resp, idx) => {
      if (!resp.success && resp.error &&
        ['messaging/invalid-registration-token', 'messaging/registration-token-not-registered']
          .includes(resp.error.code)) {
        invalidTokens.push(batch[idx]);
      }
    });
  }

  return { success, failure, invalidTokens };
}

function isEnabled() {
  return messaging !== null;
}

module.exports = { initFirebase, sendToTokens, isEnabled };
