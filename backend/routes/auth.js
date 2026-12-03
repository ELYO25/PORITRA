// Inscription / connexion / profil
const express = require('express');
const bcrypt = require('bcryptjs');
const jwt    = require('jsonwebtoken');
const db     = require('../db');
const { requireAuth } = require('../middlewares/auth');

const router = express.Router();

function signToken(user) {
  return jwt.sign(
    { id: user.id, role: user.role, email: user.email, telephone: user.telephone },
    process.env.JWT_SECRET,
    { expiresIn: process.env.JWT_EXPIRES_IN || '30d' }
  );
}

// POST /auth/register
router.post('/register', async (req, res, next) => {
  try {
    const { nom, email, telephone, password, langue } = req.body || {};
    if (!nom || (!email && !telephone) || !password)
      return res.status(400).json({ erreur: 'nom, email/telephone et password requis' });
    if (password.length < 6)
      return res.status(400).json({ erreur: 'Mot de passe : 6 caractères minimum' });

    const exists = await db.query(
      `SELECT 1 FROM users WHERE ($1::text IS NOT NULL AND email = $1)
                            OR ($2::text IS NOT NULL AND telephone = $2)`,
      [email || null, telephone || null]
    );
    if (exists.rowCount > 0) return res.status(409).json({ erreur: 'Email ou téléphone déjà utilisé' });

    const hash = await bcrypt.hash(password, 10);
    const { rows } = await db.query(
      `INSERT INTO users (nom, email, telephone, password_hash, langue)
       VALUES ($1,$2,$3,$4,$5)
       RETURNING id, nom, email, telephone, langue, role, points, date_inscription`,
      [nom, email || null, telephone || null, hash, langue || 'fr']
    );
    const user = rows[0];
    res.status(201).json({ utilisateur: user, token: signToken(user) });
  } catch (e) { next(e); }
});

// POST /auth/login
router.post('/login', async (req, res, next) => {
  try {
    const { email, telephone, password } = req.body || {};
    if ((!email && !telephone) || !password)
      return res.status(400).json({ erreur: 'Identifiant et mot de passe requis' });

    const { rows } = await db.query(
      `SELECT * FROM users WHERE ($1::text IS NOT NULL AND email = $1)
                            OR ($2::text IS NOT NULL AND telephone = $2)`,
      [email || null, telephone || null]
    );
    if (rows.length === 0) return res.status(401).json({ erreur: 'Identifiants invalides' });

    const user = rows[0];
    const ok = await bcrypt.compare(password, user.password_hash);
    if (!ok) return res.status(401).json({ erreur: 'Identifiants invalides' });

    delete user.password_hash;
    res.json({ utilisateur: user, token: signToken(user) });
  } catch (e) { next(e); }
});

// GET /auth/me
router.get('/me', requireAuth, async (req, res, next) => {
  try {
    const { rows } = await db.query(
      `SELECT id, nom, email, telephone, langue, role, points, date_inscription
       FROM users WHERE id = $1`,
      [req.user.id]
    );
    if (rows.length === 0) return res.status(404).json({ erreur: 'Utilisateur introuvable' });
    res.json({ utilisateur: rows[0] });
  } catch (e) { next(e); }
});

module.exports = router;