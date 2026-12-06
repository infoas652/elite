const bcrypt = require('bcrypt');
const mysql = require('mysql2/promise');
const fs = require('fs');
const path = require('path');
require('dotenv').config();

async function setup() {
  console.log('Setting up Elite Fabrics database...\n');

  const conn = await mysql.createConnection({
    host: process.env.DB_HOST || '127.0.0.1',
    port: parseInt(process.env.DB_PORT || '3306'),
    user: process.env.DB_USER || 'root',
    password: process.env.DB_PASSWORD || '',
    multipleStatements: true,
  });

  const schema = fs.readFileSync(path.join(__dirname, '..', 'database', 'schema.sql'), 'utf8');

  // Replace placeholder hash with real one
  const adminPassword = 'admin123';
  const hash = await bcrypt.hash(adminPassword, 10);
  const finalSchema = schema.replace('$2b$10$YourHashHere', hash);

  const statements = finalSchema.split(';').filter(s => s.trim().length > 0);
  for (const stmt of statements) {
    try {
      await conn.query(stmt);
    } catch (err) {
      if (!err.message.includes('already exists') && !err.message.includes('Duplicate')) {
        console.error(`Error: ${err.message}`);
      }
    }
  }

  console.log('Database setup complete!');
  console.log(`Admin login: username=admin, password=${adminPassword}`);
  console.log('Change the password after first login.\n');

  await conn.end();
}

setup().catch(console.error);
