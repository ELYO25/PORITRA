// Upload de photo + suivi des contributions + système de points/récompenses
const express = require('express');
const db      = require('../db');
const { requireAuth } = require('../middlewares/auth');
const { memoryUpload, processAndSave } = require('../middlewares/upload');

const router = express.Router();

// POST /contributions/photo — upload d'une photo → retourne son URL publique
router.post('/photo', requireAuth, memoryUpload.single('photo'), async (req, res, next) => {
  try {
    if (!req.file) return res.status(400).json({ erreur: 'Fichier "photo" requis' });
    const url = await processAndSave(req.file);
    res.status(201).json({ url });
  } catch (e) { next(e); }
});

// GET /contributions/mes — mes contributions
router.get('/mes', requireAuth, async (req, res, next) => {
  try {
    const { rows } = await db.query(
      `SELECT id, nom, latitude, longitude, type, statut, date_ajout, date_maj
       FROM toilettes
       WHERE ajoute_par = $1 AND statut <> 'supprime'
       ORDER BY date_ajout DESC`,
      [req.user.id]
    );
    res.json({ contributions: rows });
  } catch (e) { next(e); }
});

// GET /contributions/points — mon solde + historique des récompenses
router.get('/points', requireAuth, async (req, res, next) => {
  try {
    const u = await db.query('SELECT points FROM users WHERE id = $1', [req.user.id]);
    const r = await db.query(
      `SELECT ur.id, ur.statut, ur.date_demande, ur.date_traitement,
              r.nom, r.points_requis
       FROM user_recompenses ur
       JOIN recompenses r ON r.id = ur.recompense_id
       WHERE ur.user_id = $1
       ORDER BY ur.date_demande DESC`,
      [req.user.id]
    );
    res.json({ points: u.rows[0]?.points ?? 0, recompenses: r.rows });
  } catch (e) { next(e); }
});

// GET /contributions/recompenses — catalogue des récompenses disponibles
router.get('/recompenses', requireAuth, async (req, res, next) => {
  try {
    const { rows } = await db.query(
      'SELECT id, nom, description, points_requis, stock FROM recompenses WHERE actif = true ORDER BY points_requis ASC'
    );
    res.json({ recompenses: rows });
  } catch (e) { next(e); }
});

// POST /contributions/recompenses/:id/demander
router.post('/recompenses/:id/demander', requireAuth, async (req, res, next) => {
  try {
    const r = await db.query('SELECT * FROM recompenses WHERE id = $1 AND actif = true', [req.params.id]);
    if (r.rowCount === 0) return res.status(404).json({ erreur: 'Récompense introuvable ou inactive' });

    const recomp = r.rows[0];
    if (recomp.stock <= 0) return res.status(409).json({ erreur: 'Stock épuisé' });

    const u = await db.query('SELECT points FROM users WHERE id = $1', [req.user.id]);
    if (u.rows[0].points < recomp.points_requis)
      return res.status(409).json({ erreur: 'Points insuffisants' });

    // Débit immédiat (remboursé si refus admin)
    await db.query('UPDATE users SET points = points - $1 WHERE id = $2',
      [recomp.points_requis, req.user.id]);
    await db.query('UPDATE recompenses SET stock = stock - 1 WHERE id = $1', [recomp.id]);
    const { rows } = await db.query(
      `INSERT INTO user_recompenses (user_id, recompense_id)
       VALUES ($1,$2) RETURNING id, statut, date_demande`,
      [req.user.id, recomp.id]
    );
    res.status(201).json({ demande: rows[0] });
  } catch (e) { next(e); }
});

module.exports = router;