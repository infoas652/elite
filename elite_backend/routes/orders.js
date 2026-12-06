const express = require('express');
const router = express.Router();
const pool = require('../db');
const { authMiddleware } = require('../middleware/auth');

router.post('/', authMiddleware, async (req, res) => {
  const conn = await pool.getConnection();
  try {
    const { items, notes } = req.body;
    if (!items || items.length === 0) {
      return res.status(400).json({ error: 'لا توجد عناصر في الطلب' });
    }
    await conn.beginTransaction();

    const validatedItems = [];

    for (const item of items) {
      const [colors] = await conn.query(
        'SELECT * FROM fabric_colors WHERE id = ? AND is_active = TRUE',
        [item.fabric_color_id]
      );
      if (colors.length === 0) {
        await conn.rollback();
        return res.status(400).json({ error: `لون غير موجود: ${item.fabric_color_id}` });
      }
      const color = colors[0];
      if (color.stock_meters < item.meters) {
        await conn.rollback();
        return res.status(400).json({
          error: `الكمية المطلوبة من ${color.name_ar} (${item.meters}م) غير متوفرة`
        });
      }
      if (item.meters < color.min_order_meters) {
        await conn.rollback();
        return res.status(400).json({
          error: `الحد الأدنى للطلب من ${color.name_ar} هو ${color.min_order_meters} متر`
        });
      }
      validatedItems.push({ ...item, color });
    }

    const [orderResult] = await conn.query(
      'INSERT INTO orders (user_id, notes) VALUES (?, ?)',
      [req.user.id, notes || null]
    );
    const orderId = orderResult.insertId;

    for (const item of validatedItems) {
      await conn.query(
        'INSERT INTO order_items (order_id, fabric_color_id, meters) VALUES (?, ?, ?)',
        [orderId, item.fabric_color_id, item.meters]
      );
      await conn.query(
        'UPDATE fabric_colors SET stock_meters = stock_meters - ? WHERE id = ?',
        [item.meters, item.fabric_color_id]
      );
    }

    await conn.commit();
    res.status(201).json({ order_id: orderId, status: 'pending' });
  } catch (err) {
    await conn.rollback();
    res.status(500).json({ error: 'خطأ في الخادم' });
  } finally {
    conn.release();
  }
});

router.get('/', authMiddleware, async (req, res) => {
  try {
    const [orders] = await pool.query(
      'SELECT * FROM orders WHERE user_id = ? ORDER BY created_at DESC',
      [req.user.id]
    );
    res.json(orders);
  } catch (err) {
    res.status(500).json({ error: 'خطأ في الخادم' });
  }
});

router.get('/:id', authMiddleware, async (req, res) => {
  try {
    const [orders] = await pool.query(
      'SELECT * FROM orders WHERE id = ? AND user_id = ?',
      [req.params.id, req.user.id]
    );
    if (orders.length === 0) return res.status(404).json({ error: 'طلب غير موجود' });

    const [items] = await pool.query(
      `SELECT oi.*, fc.name_ar AS color_name, fc.code AS color_code,
       fc.image_url AS color_image, f.name_ar AS fabric_name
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

module.exports = router;
