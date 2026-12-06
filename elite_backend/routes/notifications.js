const express = require('express');
const router = express.Router();
const pool = require('../db');
const { authMiddleware, adminMiddleware } = require('../middleware/auth');
const { sendToTokens, isEnabled } = require('../firebase');

// Register/update FCM token (called by Flutter app)
router.post('/register-token', authMiddleware, async (req, res) => {
  try {
    const { token, device_type } = req.body;
    if (!token) return res.status(400).json({ error: 'التوكن مطلوب' });

    await pool.query(
      `INSERT INTO fcm_tokens (user_id, token, device_type)
       VALUES (?, ?, ?)
       ON DUPLICATE KEY UPDATE user_id = VALUES(user_id), device_type = VALUES(device_type), updated_at = NOW()`,
      [req.user.id, token, device_type || 'android']
    );
    res.json({ message: 'تم التسجيل' });
  } catch (err) {
    res.status(500).json({ error: 'خطأ في الخادم' });
  }
});

// Remove FCM token (on logout)
router.post('/unregister-token', authMiddleware, async (req, res) => {
  try {
    const { token } = req.body;
    if (token) {
      await pool.query('DELETE FROM fcm_tokens WHERE token = ?', [token]);
    }
    res.json({ message: 'تم الحذف' });
  } catch (err) {
    res.status(500).json({ error: 'خطأ في الخادم' });
  }
});

// Admin: Send notification to all users
router.post('/send', adminMiddleware, async (req, res) => {
  try {
    const { title, body, target_user_id } = req.body;
    if (!title || !body) return res.status(400).json({ error: 'العنوان والنص مطلوبان' });

    if (!isEnabled()) {
      return res.status(503).json({ error: 'خدمة الإشعارات غير مفعلة. تأكد من إعداد Firebase.' });
    }

    let tokens;
    let target = 'all';

    if (target_user_id) {
      target = 'user';
      const [rows] = await pool.query(
        'SELECT token FROM fcm_tokens WHERE user_id = ?',
        [target_user_id]
      );
      tokens = rows.map(r => r.token);
    } else {
      const [rows] = await pool.query('SELECT token FROM fcm_tokens');
      tokens = rows.map(r => r.token);
    }

    if (tokens.length === 0) {
      return res.status(400).json({ error: 'لا توجد أجهزة مسجلة لاستقبال الإشعارات' });
    }

    const result = await sendToTokens(tokens, title, body);

    // Clean up invalid tokens
    if (result.invalidTokens && result.invalidTokens.length > 0) {
      const placeholders = result.invalidTokens.map(() => '?').join(',');
      await pool.query(`DELETE FROM fcm_tokens WHERE token IN (${placeholders})`, result.invalidTokens);
    }

    // Log notification
    const [insertResult] = await pool.query(
      'INSERT INTO notifications (title, body, target, target_user_id, sent_count) VALUES (?, ?, ?, ?, ?)',
      [title, body, target, target_user_id || null, result.success]
    );

    res.json({
      id: insertResult.insertId,
      sent: result.success,
      failed: result.failure,
      total_devices: tokens.length,
    });
  } catch (err) {
    console.error('Send notification error:', err);
    res.status(500).json({ error: 'خطأ في إرسال الإشعارات' });
  }
});

// Admin: Get notification history
router.get('/history', adminMiddleware, async (req, res) => {
  try {
    const [rows] = await pool.query(
      `SELECT n.*, u.name AS target_user_name
       FROM notifications n
       LEFT JOIN users u ON u.id = n.target_user_id
       ORDER BY n.created_at DESC
       LIMIT 50`
    );
    res.json(rows);
  } catch (err) {
    res.status(500).json({ error: 'خطأ في الخادم' });
  }
});

// Admin: Get registered device count
router.get('/stats', adminMiddleware, async (req, res) => {
  try {
    const [[{ total }]] = await pool.query('SELECT COUNT(*) AS total FROM fcm_tokens');
    const [[{ android }]] = await pool.query("SELECT COUNT(*) AS android FROM fcm_tokens WHERE device_type = 'android'");
    const [[{ ios }]] = await pool.query("SELECT COUNT(*) AS ios FROM fcm_tokens WHERE device_type = 'ios'");
    res.json({ total, android, ios });
  } catch (err) {
    res.status(500).json({ error: 'خطأ في الخادم' });
  }
});

module.exports = router;
