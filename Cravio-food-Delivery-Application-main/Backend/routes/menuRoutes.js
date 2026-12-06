import express from 'express';
import {
  getMenus,
  getMenu,
  createMenu,
  updateMenu,
  deleteMenu,
  getMenusByRestaurant,
  getMenusByLocation,
} from '../controllers/menuController.js';
import ownerAuth from '../middelware/auth.js';
import auth from '../middelware/auth.js';

const router = express.Router();

// ========== SPECIFIC ROUTES FIRST (more specific paths) ==========
router.get('/all', auth, getMenus); // get all menus
// New geo-based menus lookup using restaurant geohashes
// Example: GET /api/menus/location?lat=12.9&lng=77.6
router.get('/location', auth, getMenusByLocation); // get menus by user location
router.get('/restaurant', auth, getMenusByRestaurant); // get menus of a specific restaurant
router.get('/single', getMenu); // get a specific menu item

// ========== GENERIC ROUTES (less specific paths) ==========
router.post('/', auth, ownerAuth, createMenu); // create menu item
router.put('/:id', auth, ownerAuth, updateMenu); // update menu item
router.delete('/:id', auth, ownerAuth, deleteMenu); // delete menu item

export default router;
