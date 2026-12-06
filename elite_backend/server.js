require('dotenv').config();
const express = require('express');
const cors = require('cors');
const path = require('path');
const fs = require('fs');
const app = express();

// Initialize Firebase
const { initFirebase } = require('./firebase');
initFirebase();

// Auto-migrate: create database tables on startup if missing
(async () => {
  const pool = require('./db');
  try {
    await pool.query('SELECT 1 FROM admins LIMIT 1');
    console.log('Database tables OK.');
  } catch (err) {
    console.log('Tables missing, running auto-migration...');
    try {
      const mysql2 = require('mysql2/promise');
      const conn = await mysql2.createConnection({
        host: process.env.DB_HOST || '127.0.0.1',
        port: parseInt(process.env.DB_PORT || '3306'),
        user: process.env.DB_USER || 'root',
        password: process.env.DB_PASSWORD || '',
        multipleStatements: true,
      });
      const schema = fs.readFileSync(path.join(__dirname, '..', 'database', 'schema.sql'), 'utf8');
      await conn.query(schema);
      await conn.end();
      console.log('Auto-migration complete! Tables created.');
    } catch (migErr) {
      console.error('Auto-migration failed:', migErr.message);
    }
  }
})();

app.use(cors());
app.use(express.json());
app.use('/uploads', express.static(path.join(__dirname, 'uploads')));
app.use('/admin', express.static(path.join(__dirname, '..', 'elite_admin')));

const authRoutes = require('./routes/auth');
const fabricRoutes = require('./routes/fabrics');
const orderRoutes = require('./routes/orders');
const adminRoutes = require('./routes/admin');
const uploadRoutes = require('./routes/upload');
const bannerRoutes = require('./routes/banners');
const notificationRoutes = require('./routes/notifications');

app.use('/api/auth', authRoutes);
app.use('/api/fabrics', fabricRoutes);
app.use('/api/orders', orderRoutes);
app.use('/api/admin', adminRoutes);
app.use('/api/upload', uploadRoutes);
app.use('/api/banners', bannerRoutes);
app.use('/api/notifications', notificationRoutes);

app.get('/api/health', (req, res) => {
  res.json({ status: 'ok', timestamp: new Date().toISOString() });
});

const PORT = process.env.PORT || 3000;

// SSL support
if (process.env.SSL_KEY && process.env.SSL_CERT) {
  try {
    const https = require('https');
    const sslOptions = {
      key: fs.readFileSync(process.env.SSL_KEY),
      cert: fs.readFileSync(process.env.SSL_CERT),
    };
    const SSL_PORT = process.env.SSL_PORT || 443;

    https.createServer(sslOptions, app).listen(SSL_PORT, '0.0.0.0', () => {
      console.log(`Elite Backend (HTTPS) running on port ${SSL_PORT}`);
    });

    // HTTP redirect to HTTPS
    const http = require('http');
    http.createServer((req, res) => {
      res.writeHead(301, { Location: `https://${req.headers.host}${req.url}` });
      res.end();
    }).listen(PORT, '0.0.0.0', () => {
      console.log(`HTTP redirect running on port ${PORT} -> HTTPS ${SSL_PORT}`);
    });
  } catch (err) {
    console.error('SSL setup failed:', err.message);
    console.log('Falling back to HTTP...');
    app.listen(PORT, '0.0.0.0', () => {
      console.log(`Elite Backend (HTTP) running on port ${PORT}`);
    });
  }
} else {
  app.listen(PORT, '0.0.0.0', () => {
    console.log(`Elite Backend (HTTP) running on port ${PORT}`);
  });
}
