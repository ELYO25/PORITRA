// Recherche géospatiale + ajout + signalement + modif propriétaire
const express = require('express');
const db      = require('../db');
const { requireAuth, optionalAuth } = require('../middlewares/auth');

const router = express.Router();
const SEUIL_SIGNALEMENTS = 3;

function parseSearchParams(q) {
  const lat = parseFloat(q.lat);
  const lng = parseFloat(q.lng);
  if (Number.isNaN(lat) || Number.isNaN(lng) || lat < -90 || lat > 90 || lng < -180 || lng > 180)
    return { error: 'lat/lng invalides' };

  let radius = parseFloat(q.radius);
  if (Number.isNaN(radius) || radius <= 0) radius = 2000;
  radius = Math.min(radius, 50000);

  const limit = Math.min(parseInt(q.limit, 10) || 20, 100);

  return {
    lat, lng, radius, limit,
    filtres: {
      gratuit: q.gratuit === 'true' ? true : q.gratuit === 'false' ? false : null,
      pmr:     q.pmr === 'true' ? true : null,
      type:    q.type || null,
    },
  };
}

// GET /toilettes?lat=&lng=&radius=&limit=&gratuit=&pmr=&type=
router.get('/', optionalAuth, async (req, res, next) => {
  try {
    const p = parseSearchParams(req.query);
    if (p.error) return res.status(400).json({ erreur: p.error });

    const { rows } = await db.query(
      `WITH centre AS (
         SELECT ST_SetSRID(ST_MakePoint($1, $2), 4326)::geography AS geog
       ), proches AS (
         SELECT t.*, ST_Distance(t.geog, c.geog) AS distance_m
         FROM toilettes t, centre c
         WHERE t.statut = 'actif'
           AND ST_DWithin(t.geog, c.geog, $3)
           AND ($4::bool IS NULL OR t.gratuit = $4)
           AND ($5::bool IS NULL OR t.accessible_pmr = $5)
           AND ($6::text IS NULL OR t.type::text = $6)
         ORDER BY t.geog <-> c.geog
         LIMIT $7
       )
       SELECT id, nom, latitude, longitude, type, gratuit, prix, accessible_pmr,
              horaires, photo_url, telephone_contact, distance_m,
              COALESCE((SELECT AVG(note)::float FROM avis WHERE toilette_id = proches.id), 0) AS note_moyenne,
              (SELECT COUNT(*) FROM avis WHERE toilette_id = proches.id)::int AS nb_avis,
              ROUND(distance_m / 1.4)::int AS temps_marche_s
       FROM proches
       ORDER BY distance_m ASC`,
      [p.lng, p.lat, p.radius, p.filtres.gratuit, p.filtres.pmr, p.filtres.type, p.limit]
    );

    res.json({ centre: { lat: p.lat, lng: p.lng }, rayon_m: p.radius, total: rows.length, toilettes: rows });
  } catch (e) { next(e); }
});

// GET /toilettes/:id
router.get('/:id', async (req, res, next) => {
  try {
    const { rows } = await db.query(
      `SELECT t.id, t.nom, t.latitude, t.longitude, t.type, t.gratuit, t.prix,
              t.accessible_pmr, t.horaires, t.photo_url, t.telephone_contact,
              t.statut, t.date_ajout,
              COALESCE((SELECT AVG(note)::float FROM avis WHERE toilette_id = t.id), 0) AS note_moyenne,
              (SELECT COUNT(*) FROM avis WHERE toilette_id = t.id)::int AS nb_avis
       FROM toilettes t WHERE t.id = $1 AND t.statut <> 'supprime'`,
      [req.params.id]
    );
    if (rows.length === 0) return res.status(404).json({ erreur: 'Toilette introuvable' });
    res.json({ toilette: rows[0] });
  } catch (e) { next(e); }
});

// POST /toilettes — création (statut a_verifier)
router.post('/', requireAuth, async (req, res, next) => {
  try {
    const b = req.body || {};
    if (typeof b.latitude !== 'number' || typeof b.longitude !== 'number')
      return res.status(400).json({ erreur: 'latitude et longitude requis (nombres)' });

    const types = ['public', 'commerce', 'station', 'restaurant', 'autre'];
    const type = types.includes(b.type) ? b.type : 'public';

    const { rows } = await db.query(
      `INSERT INTO toilettes
       (nom, latitude, longitude, type, gratuit, prix, accessible_pmr,
        horaires, photo_url, telephone_contact, ajoute_par)
       VALUES ($1,$2,$3,$4,$5,$6,$7,$8,$9,$10,$11)
       RETURNING id, nom, latitude, longitude, statut, date_ajout`,
      [
        b.nom || null, b.latitude, b.longitude, type,
        b.gratuit !== false, b.prix ?? null, !!b.accessible_pmr,
        b.horaires || null, b.photo_url || null, b.telephone_contact || null,
        req.user.id,
      ]
    );
    res.status(201).json({
      toilette: rows[0],
      message: 'Toilette enregistrée, en attente de validation communautaire',
    });
  } catch (e) { next(e); }
});

// POST /toilettes/:id/report — signalement 1-clic
router.post('/:id/report', requireAuth, async (req, res, next) => {
  try {
    const motifs = ['n_existe_plus', 'fermee', 'sale', 'deplacee', 'autre'];
    const { motif } = req.body || {};
    if (!motifs.includes(motif))
      return res.status(400).json({ erreur: `motif requis parmi : ${motifs.join(', ')}` });

    const t = await db.query('SELECT id, statut FROM toilettes WHERE id = $1', [req.params.id]);
    if (t.rowCount === 0) return res.status(404).json({ erreur: 'Toilette introuvable' });

    await db.query(
      'INSERT INTO signalements (toilette_id, utilisateur_id, motif) VALUES ($1,$2,$3)',
      [req.params.id, req.user.id, motif]
    );

    const { rows } = await db.query(
      'SELECT COUNT(*)::int AS n FROM signalements WHERE toilette_id = $1',
      [req.params.id]
    );
    let masquee = false;
    if (rows[0].n >= SEUIL_SIGNALEMENTS && t.rows[0].statut === 'actif') {
      await db.query(`UPDATE toilettes SET statut = 'signale', date_maj = NOW() WHERE id = $1`, [req.params.id]);
      masquee = true;
    }
    res.status(201).json({
      ok: true, masquee,
      message: masquee ? 'Toilette masquée automatiquement (seuil de signalements atteint)' : 'Signalement enregistré',
    });
  } catch (e) { next(e); }
});

// PATCH /toilettes/:id — édition par le propriétaire (repasse en a_verifier) ou modo/admin
router.patch('/:id', requireAuth, async (req, res, next) => {
  try {
    const cur = await db.query('SELECT ajoute_par, statut FROM toilettes WHERE id = $1', [req.params.id]);
    if (cur.rowCount === 0) return res.status(404).json({ erreur: 'Toilette introuvable' });

    const isOwner = cur.rows[0].ajoute_par === req.user.id;
    const isModo  = ['moderateur', 'admin'].includes(req.user.role);
    if (!isOwner && !isModo) return res.status(403).json({ erreur: 'Non autorisé' });

    const b = req.body || {};
    const fields = [];
    const values = [];
    const add = (col, val) => { values.push(val); fields.push(`${col} = $${values.length}`); };

    if (b.nom !== undefined)               add('nom', b.nom);
    if (b.type !== undefined)              add('type', b.type);
    if (b.gratuit !== undefined)           add('gratuit', !!b.gratuit);
    if (b.prix !== undefined)              add('prix', b.prix);
    if (b.accessible_pmr !== undefined)    add('accessible_pmr', !!b.accessible_pmr);
    if (b.horaires !== undefined)          add('horaires', b.horaires);
    if (b.photo_url !== undefined)         add('photo_url', b.photo_url);
    if (b.telephone_contact !== undefined) add('telephone_contact', b.telephone_contact);
    if (b.latitude !== undefined)          add('latitude', b.latitude);
    if (b.longitude !== undefined)         add('longitude', b.longitude);

    if (fields.length === 0) return res.status(400).json({ erreur: 'Aucun champ à modifier' });
    if (!isModo) fields.push(`statut = 'a_verifier'`);
    fields.push('date_maj = NOW()');

    values.push(req.params.id);
    const { rows } = await db.query(
      `UPDATE toilettes SET ${fields.join(', ')} WHERE id = $${values.length}
       RETURNING id, nom, latitude, longitude, statut, date_maj`,
      values
    );
    res.json({ toilette: rows[0] });
  } catch (e) { next(e); }
});

module.exports = router;