// Upload + compression (obligatoire pour économiser la data mobile)
const multer  = require('multer');
const sharp   = require('sharp');
const path    = require('path');
const fs      = require('fs');
const crypto  = require('crypto');

const uploadDir = path.resolve(process.env.UPLOAD_DIR || './uploads');
if (!fs.existsSync(uploadDir)) fs.mkdirSync(uploadDir, { recursive: true });

const memoryUpload = multer({
  storage: multer.memoryStorage(),
  limits: { fileSize: 5 * 1024 * 1024 }, // 5 Mo max en entrée
  fileFilter: (_req, file, cb) => {
    if (!file.mimetype.startsWith('image/')) return cb(new Error('Seules les images sont acceptées'));
    cb(null, true);
  },
});

// Compresse en WebP 1280px / q70 (~80–150 Ko en sortie), retourne l'URL publique
async function processAndSave(file) {
  const filename = `${crypto.randomBytes(12).toString('hex')}.webp`;
  await sharp(file.buffer)
    .rotate()
    .resize({ width: 1280, height: 1280, fit: 'inside', withoutEnlargement: true })
    .webp({ quality: 70 })
    .toFile(path.join(uploadDir, filename));
  return `/uploads/${filename}`;
}

module.exports = { memoryUpload, processAndSave, uploadDir };