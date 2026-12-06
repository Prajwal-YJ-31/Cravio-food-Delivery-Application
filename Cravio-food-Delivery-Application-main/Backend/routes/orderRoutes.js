import express from 'express';
import {
  getOrders,
  getOrder,
  createOrder,
  updateOrder,
  deleteOrder,
  checkout,
  getOrdersForRestaurant,
  processPayment,
  updateOrderStatus
} from '../controllers/orderController.js';
import auth from '../middelware/auth.js';
import ownerAuth from '../middelware/auth.js';
const router = express.Router();

router.get('/', auth, getOrders);
router.get('/:id', auth, getOrder);
router.get('/restaurant/orders', auth, ownerAuth, getOrdersForRestaurant);
router.post('/', auth, createOrder);
router.post('/checkout', auth, checkout); // Phase 1: create order from cart
router.post('/payment/process', auth, processPayment); // Phase 2: process payment with order_id, amount, paymentType
router.put('/:id', auth, updateOrder);
router.delete('/:id', auth, deleteOrder);
router.put('/:id/status', auth, updateOrderStatus);

export default router;
