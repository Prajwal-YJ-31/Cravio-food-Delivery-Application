import express from 'express';
import {
  getCarts,
  getCart,
  createCart,
  updateCart,
  deleteCart,
  addToCart,
  removeFromCart,
  updateCartItemQuantity,
  clearCart
} from '../controllers/cartController.js';
import auth from '../middelware/auth.js';

const router = express.Router();

router.get('/', auth, getCarts);// all carts for admin
router.get('/my', auth, getCart); // user's cart
router.post('/', auth, createCart);
router.put('/:id', auth, updateCart);
router.delete('/:id', auth, deleteCart);
router.post('/add', auth, addToCart);
router.post('/remove', auth, removeFromCart);
router.post('/update-quantity', auth, updateCartItemQuantity);
router.delete('/clear', auth, clearCart);

export default router;
