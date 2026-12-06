import express from 'express';
import multer from 'multer';
import imagekit from '../config/imagekit.js';

const router = express.Router();

const storage = multer.memoryStorage();
const upload = multer({ storage });

//formdata with key 'image' is expected,  then file is uploaded to ImageKit

router.post('/', upload.single('image'), async (req, res) => {
  try {
    if (!req.file) return res.status(400).json({ message: 'No file uploaded' });

    const result = await imagekit.upload({
      file: req.file.buffer,
      fileName: req.file.originalname,
      folder: '/cravio'
    });

    res.json({ url: result.url }); // send back the image URL to menu photos and restaurant photos , user photos
  } catch (error) {
    res.status(500).json({ message: 'Upload failed', error: error.message });
  }
});

export default router;