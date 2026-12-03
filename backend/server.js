// Point d'entrée : démarrage Express + montage des routes
require('dotenv').config();
const express = require('express');
const cors = require('cors');
const path = require('path');
const fs = require('fs');

const { pool } = require('./db');
const authRoutes = require('./routes/auth');
const toilettesRoutes = require('./routes/toilettes');
const contributionsRoutes = require('./routes/contributions');
const adminRoutes = require('./routes/admin');

const app = express();
const PORT = process.env.PORT || 3000;
const uploadDir = path.resolve(process.env.UPLOAD_DIR || './uploads');

if (!fs.existsSync(uploadDir)) fs.mkdirSync(uploadDir, { recursive: true });

app.use(cors());
app.use(express.json({ limit: '1mb' }));
app.use(express.urlencoded({ extended: true }));

// Photos servies avec cache long (immutable : le nom de fichier est unique)
app.use('/uploads', express.static(uploadDir, { maxAge: '365d', immutable: true }));

// Health check
app.get('/health', async (req, res) => {
  try {
    await pool.query('SELECT 1');
    res.json({ ok: true, db: 'up', time: new Date().toISOString() });
  } catch (e) {
    res.status(503).json({ ok: false, db: 'down', error: e.message });
  }
});

// Routes
app.use('/auth', authRoutes);
app.use('/toilettes', toilettesRoutes);
app.use('/contributions', contributionsRoutes);
app.use('/admin', adminRoutes);

// 404
app.use((req, res) => res.status(404).json({ erreur: 'Route inconnue' }));

// Erreurs globales
app.use((err, req, res, _next) => {
  console.error('❌ Erreur non gérée:', err);
  res.status(err.status || 500).json({ erreur: err.message || 'Erreur serveur' });
});

const server = app.listen(PORT, () => {
  console.log(`✅ Poritra API démarrée : http://localhost:${PORT}`);
});

process.on('SIGTERM', async () => {
  console.log('Arrêt propre...');
  server.close();
  await pool.end();
  process.exit(0);
});