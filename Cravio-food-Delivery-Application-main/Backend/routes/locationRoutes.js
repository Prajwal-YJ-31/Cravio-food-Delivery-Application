import express from 'express';
import { reverseGeocode } from '../controllers/locationController.js';

const router = express.Router();

// Receive lat/lng from user and send back resolved address
router.get('/reverse-geocode', reverseGeocode);

export default router;

