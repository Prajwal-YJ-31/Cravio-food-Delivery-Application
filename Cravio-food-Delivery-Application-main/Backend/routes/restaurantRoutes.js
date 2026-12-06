import express from 'express';
import {
  getRestaurants,
  getRestaurant,
  createRestaurant,
  updateRestaurant,
  getRestaurantsNearby,
  deleteRestaurant,
  getAllRestaurants,
  getRestaurantById
} from '../controllers/restaurantController.js';
import ownerAuth from '../middelware/auth.js';
import auth from '../middelware/auth.js';

const router = express.Router();
router.get('/rest', getRestaurantById);

// Public routes (no auth) - Specific paths first
router.get('/search/:name', getRestaurants); // get restaurants by name search (public)
// New geo-based nearby search (lat/lng + geohash)
// Example: GET /api/restaurants/nearby?lat=12.9&lng=77.6
router.get('/nearby', getRestaurantsNearby);

// Protected routes - Specific paths before general paths
 // get restaurant by ID (public)
router.get('/all', auth, getAllRestaurants); // get all restaurants (protected)
router.get('/', auth, getRestaurant); // get single restaurant of logged in owner (protected)
router.post('/', auth, ownerAuth, createRestaurant); // restaurant creation (protected)
router.put('/:id', auth, ownerAuth, updateRestaurant); // restaurant updation (protected)
router.delete('/:id', auth, ownerAuth, deleteRestaurant); // restaurant deletion (protected)

export default router;
