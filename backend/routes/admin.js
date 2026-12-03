// Espace modérateur/admin : validation, récompenses, utilisateurs, statistiques
const express = require('express');
const db      = require('../db');
const { requireAuth, requireRole } = require('../middlewares/auth');

const router = express.Router();
router.use(requireAuth, requireRole('moderateur', 'admin'));

// ---------- Toilettes ----------

// GET /admin/toilettes?statut=a_verifier
router.get('/toilettes', async (req, res, next) => {
  try {
    const statut = req.query.statut || 'a_verifier';
    const { rows } = await db.query(
      `SELECT t.*, u.nom AS contributeur, u.id AS contributeur_id
       FROM toilettes t
       LEFT JOIN users u ON u.id = t.ajoute_par
       WHERE t.statut = $1
       ORDER BY t.date_ajout ASC`,
      [statut]
    );
    res.json({ toilettes: rows });
  } catch (e) { next(e); }
});

// PATCH /admin/toilettes/:id/valider → actif + 10 points au contributeur
router.patch('/toilettes/:id/valider', async (req, res, next) => {
  try {
    const t = await db.query('SELECT id, ajoute_par, statut FROM toilettes WHERE id = $1', [req.params.id]);
    if (t.rowCount === 0) return res.status(404).json({ erreur: 'Toilette introuvable' });
    if (t.rows[0].statut === 'actif') return res.status(409).json({ erreur: 'Déjà validée' });

    await db.query(`UPDATE toilettes SET statut = 'actif', date_maj = NOW() WHERE id = $1`, [req.params.id]);

    let points = 0;
    if (t.rows[0].ajoute_par) {
      points = 10;
      await db.query('UPDATE users SET points = points + $1 WHERE id = $2',
        [points, t.rows[0].ajoute_par]);
    }
    res.json({ ok: true, points_attribues: points });
  } catch (e) { next(e); }
});

// PATCH /admin/toilettes/:id/rejeter
router.patch('/toilettes/:id/rejeter', async (req, res, next) => {
  try {
    const { rows } = await db.query(
      `UPDATE toilettes SET statut = 'rejete', date_maj = NOW()
       WHERE id = $1 RETURNING id, statut`,
      [req.params.id]
    );
    if (rows.length === 0) return res.status(404).json({ erreur: 'Toilette introuvable' });
    res.json({ toilette: rows[0] });
  } catch (e) { next(e); }
});

// ---------- Récompenses ----------

// POST /admin/recompenses (admin uniquement)
router.post('/recompenses', requireRole('admin'), async (req, res, next) => {
  try {
    const { nom, description, points_requis, stock } = req.body || {};
    if (!nom || !points_requis)
      return res.status(400).json({ erreur: 'nom et points_requis requis' });
    const { rows } = await db.query(
      `INSERT INTO recompenses (nom, description, points_requis, stock)
       VALUES ($1,$2,$3,$4) RETURNING *`,
      [nom, description || null, points_requis, stock ?? 0]
    );
    res.status(201).json({ recompense: rows[0] });
  } catch (e) { next(e); }
});

// GET /admin/recompenses
router.get('/recompenses', async (_req, res, next) => {
  try {
    const { rows } = await db.query('SELECT * FROM recompenses ORDER BY date_creation DESC');
    res.json({ recompenses: rows });
  } catch (e) { next(e); }
});

// GET /admin/demandes?statut=en_attente
router.get('/demandes', async (req, res, next) => {
  try {
    const statut = req.query.statut || 'en_attente';
    const { rows } = await db.query(
      `SELECT ur.*, u.nom AS utilisateur, r.nom AS recompense, r.points_requis
       FROM user_recompenses ur
       JOIN users u ON u.id = ur.user_id
       JOIN recompenses r ON r.id = ur.recompense_id
       WHERE ur.statut = $1
       ORDER BY ur.date_demande ASC`,
      [statut]
    );
    res.json({ demandes: rows });
  } catch (e) { next(e); }
});

// PATCH /admin/demandes/:id → valider / refuser / marquer utilisée
router.patch('/demandes/:id', async (req, res, next) => {
  try {
    const { statut } = req.body || {};
    if (!['validee', 'refusee', 'utilisee'].includes(statut))
      return res.status(400).json({ erreur: 'statut invalide' });

    const d = await db.query(
      `SELECT ur.*, r.points_requis, r.id AS r_id
       FROM user_recompenses ur JOIN recompenses r ON r.id = ur.recompense_id
       WHERE ur.id = $1`,
      [req.params.id]
    );
    if (d.rowCount === 0) return res.status(404).json({ erreur: 'Demande introuvable' });
    const dem = d.rows[0];
    if (dem.statut !== 'en_attente') return res.status(409).json({ erreur: 'Demande déjà traitée' });

    await db.query(
      'UPDATE user_recompenses SET statut = $1, date_traitement = NOW() WHERE id = $2',
      [statut, req.params.id]
    );

    if (statut === 'refusee') {
      await db.query('UPDATE users SET points = points + $1 WHERE id = $2',
        [dem.points_requis, dem.user_id]);
      await db.query('UPDATE recompenses SET stock = stock + 1 WHERE id = $1', [dem.r_id]);
    }
    res.json({ ok: true, statut });
  } catch (e) { next(e); }
});

// ---------- Utilisateurs (admin uniquement) ----------

router.get('/users', requireRole('admin'), async (_req, res, next) => {
  try {
    const { rows } = await db.query(
      `SELECT id, nom, email, telephone, langue, role, points, date_inscription
       FROM users ORDER BY date_inscription DESC`
    );
    res.json({ utilisateurs: rows });
  } catch (e) { next(e); }
});

router.patch('/users/:id/role', requireRole('admin'), async (req, res, next) => {
  try {
    const { role } = req.body || {};
    if (!['user', 'moderateur', 'admin'].includes(role))
      return res.status(400).json({ erreur: 'rôle invalide' });
    const { rows } = await db.query(
      'UPDATE users SET role = $1 WHERE id = $2 RETURNING id, nom, role',
      [role, req.params.id]
    );
    if (rows.length === 0) return res.status(404).json({ erreur: 'Utilisateur introuvable' });
    res.json({ utilisateur: rows[0] });
  } catch (e) { next(e); }
});

// ---------- Statistiques ----------

router.get('/stats', async (_req, res, next) => {
  try {
    const [toilettes, users, sig, contrib] = await Promise.all([
      db.query(`SELECT statut, COUNT(*)::int AS n FROM toilettes GROUP BY statut`),
      db.query(`SELECT role,   COUNT(*)::int AS n FROM users GROUP BY role`),
      db.query(`SELECT COUNT(*)::int AS n FROM signalements`),
      db.query(`SELECT COUNT(DISTINCT ajoute_par)::int AS n FROM toilettes WHERE ajoute_par IS NOT NULL`),
    ]);
    res.json({
      toilettes_par_statut:     Object.fromEntries(toilettes.rows.map(r => [r.statut, r.n])),
      utilisateurs_par_role:    Object.fromEntries(users.rows.map(r => [r.role, r.n])),
      signalements_total:       sig.rows[0].n,
      contributeurs_uniques:    contrib.rows[0].n,
    });
  } catch (e) { next(e); }
});

module.exports = router;