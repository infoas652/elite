const express = require('express');
const router = express.Router();
const bcrypt = require('bcrypt');
const jwt = require('jsonwebtoken');
const pool = require('../db');
const { adminMiddleware } = require('../middleware/auth');

// Admin login
router.post('/login', async (req, res) => {
  try {
    const { username, password } = req.body;
    const [rows] = await pool.query('SELECT * FROM admins WHERE username = ?', [username]);
    if (rows.length === 0) return res.status(401).json({ error: 'بيانات غير صحيحة' });
    const valid = await bcrypt.compare(password, rows[0].password_hash);
    if (!valid) return res.status(401).json({ error: 'بيانات غير صحيحة' });
    const token = jwt.sign({ id: rows[0].id, role: 'admin' }, process.env.JWT_SECRET, { expiresIn: '7d' });
    res.json({ token, admin: { id: rows[0].id, name: rows[0].name } });
  } catch (err) {
    res.status(500).json({ error: 'خطأ في الخادم' });
  }
});

// Setup first admin (only if none exist)
router.post('/setup', async (req, res) => {
  try {
    const [existing] = await pool.query('SELECT COUNT(*) AS count FROM admins');
    if (existing[0].count > 0) return res.status(403).json({ error: 'تم إعداد المدير مسبقاً' });
    const { username, password, name } = req.body;
    const hash = await bcrypt.hash(password, 10);
    await pool.query('INSERT INTO admins (username, password_hash, name) VALUES (?, ?, ?)', [username, hash, name]);
    res.status(201).json({ message: 'تم إنشاء حساب المدير' });
  } catch (err) {
    res.status(500).json({ error: 'خطأ في الخادم' });
  }
});

// Dashboard stats
router.get('/dashboard', adminMiddleware, async (req, res) => {
  try {
    const [[{ totalOrders }]] = await pool.query('SELECT COUNT(*) AS totalOrders FROM orders');
    const [[{ pendingOrders }]] = await pool.query("SELECT COUNT(*) AS pendingOrders FROM orders WHERE status = 'pending'");
    const [[{ totalCustomers }]] = await pool.query('SELECT COUNT(*) AS totalCustomers FROM users');
    const [[{ totalFabrics }]] = await pool.query('SELECT COUNT(*) AS totalFabrics FROM fabrics WHERE is_active = TRUE');
    const [[{ totalColors }]] = await pool.query('SELECT COUNT(*) AS totalColors FROM fabric_colors WHERE is_active = TRUE');
    const [recentOrders] = await pool.query(
      `SELECT o.*, u.name AS customer_name, u.phone AS customer_phone
       FROM orders o JOIN users u ON u.id = o.user_id
       ORDER BY o.created_at DESC LIMIT 10`
    );
    const [statusCounts] = await pool.query(
      'SELECT status, COUNT(*) AS count FROM orders GROUP BY status'
    );
    res.json({ totalOrders, pendingOrders, totalCustomers, totalFabrics, totalColors, recentOrders, statusCounts });
  } catch (err) {
    res.status(500).json({ error: 'خطأ في الخادم' });
  }
});

// CRUD Fabrics
router.get('/fabrics', adminMiddleware, async (req, res) => {
  try {
    const [rows] = await pool.query('SELECT * FROM fabrics ORDER BY created_at DESC');
    res.json(rows);
  } catch (err) {
    res.status(500).json({ error: 'خطأ في الخادم' });
  }
});

router.post('/fabrics', adminMiddleware, async (req, res) => {
  try {
    const { name, name_ar, description_ar, category, image_url } = req.body;
    const [result] = await pool.query(
      'INSERT INTO fabrics (name, name_ar, description_ar, category, image_url) VALUES (?, ?, ?, ?, ?)',
      [name, name_ar, description_ar || '', category, image_url || null]
    );
    res.status(201).json({ id: result.insertId });
  } catch (err) {
    res.status(500).json({ error: 'خطأ في الخادم' });
  }
});

router.put('/fabrics/:id', adminMiddleware, async (req, res) => {
  try {
    const { name, name_ar, description_ar, category, image_url, is_active } = req.body;
    await pool.query(
      'UPDATE fabrics SET name=?, name_ar=?, description_ar=?, category=?, image_url=?, is_active=? WHERE id=?',
      [name, name_ar, description_ar, category, image_url, is_active, req.params.id]
    );
    res.json({ message: 'تم التحديث' });
  } catch (err) {
    res.status(500).json({ error: 'خطأ في الخادم' });
  }
});

router.delete('/fabrics/:id', adminMiddleware, async (req, res) => {
  try {
    await pool.query('UPDATE fabrics SET is_active = FALSE WHERE id = ?', [req.params.id]);
    res.json({ message: 'تم الحذف' });
  } catch (err) {
    res.status(500).json({ error: 'خطأ في الخادم' });
  }
});

// CRUD Fabric Colors
router.get('/fabrics/:fabricId/colors', adminMiddleware, async (req, res) => {
  try {
    const [rows] = await pool.query(
      'SELECT * FROM fabric_colors WHERE fabric_id = ? ORDER BY CAST(code AS UNSIGNED)',
      [req.params.fabricId]
    );
    res.json(rows);
  } catch (err) {
    res.status(500).json({ error: 'خطأ في الخادم' });
  }
});

router.post('/colors', adminMiddleware, async (req, res) => {
  try {
    const { fabric_id, name_ar, code, hex_color, image_url, stock_meters, min_order_meters } = req.body;
    const [result] = await pool.query(
      'INSERT INTO fabric_colors (fabric_id, name_ar, code, hex_color, image_url, stock_meters, min_order_meters) VALUES (?, ?, ?, ?, ?, ?, ?)',
      [fabric_id, name_ar, code, hex_color || '#CCCCCC', image_url || null, stock_meters || 0, min_order_meters || 1]
    );
    res.status(201).json({ id: result.insertId });
  } catch (err) {
    res.status(500).json({ error: 'خطأ في الخادم' });
  }
});

router.put('/colors/:id', adminMiddleware, async (req, res) => {
  try {
    const { name_ar, code, hex_color, image_url, stock_meters, min_order_meters, is_active } = req.body;
    await pool.query(
      'UPDATE fabric_colors SET name_ar=?, code=?, hex_color=?, image_url=?, stock_meters=?, min_order_meters=?, is_active=? WHERE id=?',
      [name_ar, code, hex_color, image_url, stock_meters, min_order_meters, is_active, req.params.id]
    );
    res.json({ message: 'تم التحديث' });
  } catch (err) {
    res.status(500).json({ error: 'خطأ في الخادم' });
  }
});

router.delete('/colors/:id', adminMiddleware, async (req, res) => {
  try {
    await pool.query('UPDATE fabric_colors SET is_active = FALSE WHERE id = ?', [req.params.id]);
    res.json({ message: 'تم الحذف' });
  } catch (err) {
    res.status(500).json({ error: 'خطأ في الخادم' });
  }
});

// Orders management
router.get('/orders', adminMiddleware, async (req, res) => {
  try {
    const { status } = req.query;
    let sql = `SELECT o.*, u.name AS customer_name, u.phone AS customer_phone, u.address AS customer_address
               FROM orders o JOIN users u ON u.id = o.user_id`;
    const params = [];
    if (status) { sql += ' WHERE o.status = ?'; params.push(status); }
    sql += ' ORDER BY o.created_at DESC';
    const [rows] = await pool.query(sql, params);
    res.json(rows);
  } catch (err) {
    res.status(500).json({ error: 'خطأ في الخادم' });
  }
});

router.get('/orders/:id', adminMiddleware, async (req, res) => {
  try {
    const [orders] = await pool.query(
      `SELECT o.*, u.name AS customer_name, u.phone AS customer_phone, u.address AS customer_address
       FROM orders o JOIN users u ON u.id = o.user_id WHERE o.id = ?`,
      [req.params.id]
    );
    if (orders.length === 0) return res.status(404).json({ error: 'طلب غير موجود' });
    const [items] = await pool.query(
      `SELECT oi.*, fc.name_ar AS color_name, fc.code AS color_code, f.name_ar AS fabric_name
       FROM order_items oi
       JOIN fabric_colors fc ON fc.id = oi.fabric_color_id
       JOIN fabrics f ON f.id = fc.fabric_id
       WHERE oi.order_id = ?`,
      [req.params.id]
    );
    res.json({ ...orders[0], items });
  } catch (err) {
    res.status(500).json({ error: 'خطأ في الخادم' });
  }
});

router.put('/orders/:id/status', adminMiddleware, async (req, res) => {
  try {
    const { status } = req.body;
    const validStatuses = ['pending', 'accepted', 'cutting', 'delivering', 'delivered'];
    if (!validStatuses.includes(status)) {
      return res.status(400).json({ error: 'حالة غير صالحة' });
    }
    await pool.query('UPDATE orders SET status = ? WHERE id = ?', [status, req.params.id]);

    // Auto-notify customer about order status change
    const statusAr = {
      pending: 'بالانتظار', accepted: 'تم القبول',
      cutting: 'قيد القص', delivering: 'قيد التوصيل', delivered: 'وصلت'
    };
    try {
      const { sendToTokens, isEnabled } = require('../firebase');
      if (isEnabled()) {
        const [orders] = await pool.query('SELECT user_id FROM orders WHERE id = ?', [req.params.id]);
        if (orders.length > 0) {
          const [tokens] = await pool.query('SELECT token FROM fcm_tokens WHERE user_id = ?', [orders[0].user_id]);
          if (tokens.length > 0) {
            await sendToTokens(
              tokens.map(t => t.token),
              `تحديث الطلب #${req.params.id}`,
              `حالة طلبك: ${statusAr[status]}`,
              { type: 'order_status', order_id: String(req.params.id) }
            );
          }
        }
      }
    } catch (_) {}

    res.json({ message: 'تم تحديث حالة الطلب' });
  } catch (err) {
    res.status(500).json({ error: 'خطأ في الخادم' });
  }
});

// Customers
router.get('/customers', adminMiddleware, async (req, res) => {
  try {
    const [rows] = await pool.query(
      `SELECT u.*, COUNT(o.id) AS order_count
       FROM users u LEFT JOIN orders o ON o.user_id = u.id
       GROUP BY u.id ORDER BY u.created_at DESC`
    );
    res.json(rows);
  } catch (err) {
    res.status(500).json({ error: 'خطأ في الخادم' });
  }
});

// Inventory summary
router.get('/inventory', adminMiddleware, async (req, res) => {
  try {
    const [rows] = await pool.query(
      `SELECT fc.*, f.name_ar AS fabric_name
       FROM fabric_colors fc
       JOIN fabrics f ON f.id = fc.fabric_id
       WHERE fc.is_active = TRUE
       ORDER BY fc.stock_meters ASC`
    );
    res.json(rows);
  } catch (err) {
    res.status(500).json({ error: 'خطأ في الخادم' });
  }
});

// Banners CRUD
router.get('/banners', adminMiddleware, async (req, res) => {
  try {
    const [rows] = await pool.query('SELECT * FROM banners ORDER BY sort_order ASC, created_at DESC');
    res.json(rows);
  } catch (err) {
    res.status(500).json({ error: 'خطأ في الخادم' });
  }
});

router.post('/banners', adminMiddleware, async (req, res) => {
  try {
    const { title, image_url, link_url, sort_order } = req.body;
    const [result] = await pool.query(
      'INSERT INTO banners (title, image_url, link_url, sort_order) VALUES (?, ?, ?, ?)',
      [title || null, image_url, link_url || null, sort_order || 0]
    );
    res.status(201).json({ id: result.insertId });
  } catch (err) {
    res.status(500).json({ error: 'خطأ في الخادم' });
  }
});

router.put('/banners/:id', adminMiddleware, async (req, res) => {
  try {
    const { title, image_url, link_url, sort_order, is_active } = req.body;
    await pool.query(
      'UPDATE banners SET title=?, image_url=?, link_url=?, sort_order=?, is_active=? WHERE id=?',
      [title, image_url, link_url, sort_order || 0, is_active, req.params.id]
    );
    res.json({ message: 'تم التحديث' });
  } catch (err) {
    res.status(500).json({ error: 'خطأ في الخادم' });
  }
});

router.delete('/banners/:id', adminMiddleware, async (req, res) => {
  try {
    await pool.query('DELETE FROM banners WHERE id = ?', [req.params.id]);
    res.json({ message: 'تم الحذف' });
  } catch (err) {
    res.status(500).json({ error: 'خطأ في الخادم' });
  }
});

module.exports = router;
