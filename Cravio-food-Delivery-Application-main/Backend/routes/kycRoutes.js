import express from 'express';
import { verifyPan } from '../controllers/kycController.js';
import auth from '../middelware/auth.js';

const router = express.Router();

// Verify PAN for restaurant owner using Setu
router.post('/pan/verify', auth, verifyPan);

export default router;

