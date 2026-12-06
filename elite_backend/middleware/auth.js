const jwt = require('jsonwebtoken');
const pool = require('../db');

function authMiddleware(req, res, next) {
  const header = req.headers.authorization;
  if (!header || !header.startsWith('Bearer ')) {
    return res.status(401).json({ error: 'يرجى تسجيل الدخول' });
  }
  try {
    const decoded = jwt.verify(header.split(' ')[1], process.env.JWT_SECRET);
    req.user = decoded;
    next();
  } catch {
    return res.status(401).json({ error: 'جلسة منتهية، يرجى تسجيل الدخول مجدداً' });
  }
}

function adminMiddleware(req, res, next) {
  const header = req.headers.authorization;
  if (!header || !header.startsWith('Bearer ')) {
    return res.status(401).json({ error: 'غير مصرح' });
  }
  try {
    const decoded = jwt.verify(header.split(' ')[1], process.env.JWT_SECRET);
    if (decoded.role !== 'admin' && decoded.role !== 'employee') {
      return res.status(403).json({ error: 'صلاحيات غير كافية' });
    }
    req.admin = decoded;
    next();
  } catch {
    return res.status(401).json({ error: 'جلسة منتهية' });
  }
}

function requirePermission(...perms) {
  return (req, res, next) => {
    if (!req.admin) return res.status(401).json({ error: 'غير مصرح' });
    if (req.admin.role === 'admin') return next();
    const userPerms = req.admin.permissions || [];
    const has = perms.some(p => userPerms.includes(p));
    if (!has) return res.status(403).json({ error: 'ليس لديك صلاحية لهذا الإجراء' });
    next();
  };
}

function requireAdmin(req, res, next) {
  if (!req.admin || req.admin.role !== 'admin') {
    return res.status(403).json({ error: 'هذا الإجراء متاح للمدير فقط' });
  }
  next();
}

module.exports = { authMiddleware, adminMiddleware, requirePermission, requireAdmin };
