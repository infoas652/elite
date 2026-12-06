const express = require('express');
const router = express.Router();
const pool = require('../db');

router.get('/', async (req, res) => {
  try {
    const { category, search } = req.query;
    let sql = 'SELECT * FROM fabrics WHERE is_active = TRUE';
    const params = [];
    if (category && category !== 'all') {
      sql += ' AND category = ?';
      params.push(category);
    }
    if (search) {
      sql += ' AND (name_ar LIKE ? OR name LIKE ?)';
      params.push(`%${search}%`, `%${search}%`);
    }
    sql += ' ORDER BY created_at DESC';
    const [rows] = await pool.query(sql, params);
    res.json(rows);
  } catch (err) {
    res.status(500).json({ error: 'خطأ في الخادم' });
  }
});

router.get('/:id', async (req, res) => {
  try {
    const [fabrics] = await pool.query('SELECT * FROM fabrics WHERE id = ? AND is_active = TRUE', [req.params.id]);
    if (fabrics.length === 0) return res.status(404).json({ error: 'قماش غير موجود' });
    res.json(fabrics[0]);
  } catch (err) {
    res.status(500).json({ error: 'خطأ في الخادم' });
  }
});

router.get('/:id/colors', async (req, res) => {
  try {
    const { search } = req.query;
    let sql = 'SELECT id, fabric_id, name_ar, code, hex_color, image_url, min_order_meters, is_active, ' +
      'CASE WHEN stock_meters <= 0 THEN FALSE ELSE TRUE END AS available ' +
      'FROM fabric_colors WHERE fabric_id = ? AND is_active = TRUE';
    const params = [req.params.id];
    if (search) {
      sql += ' AND (name_ar LIKE ? OR code LIKE ?)';
      params.push(`%${search}%`, `%${search}%`);
    }
    sql += ' ORDER BY CAST(code AS UNSIGNED)';
    const [rows] = await pool.query(sql, params);
    res.json(rows);
  } catch (err) {
    res.status(500).json({ error: 'خطأ في الخادم' });
  }
});

router.get('/colors/:colorId', async (req, res) => {
  try {
    const [rows] = await pool.query(
      `SELECT fc.*, f.name_ar AS fabric_name_ar,
       CASE WHEN fc.stock_meters <= 0 THEN FALSE ELSE TRUE END AS available
       FROM fabric_colors fc
       JOIN fabrics f ON f.id = fc.fabric_id
       WHERE fc.id = ? AND fc.is_active = TRUE`,
      [req.params.colorId]
    );
    if (rows.length === 0) return res.status(404).json({ error: 'لون غير موجود' });
    res.json(rows[0]);
  } catch (err) {
    res.status(500).json({ error: 'خطأ في الخادم' });
  }
});

module.exports = router;
