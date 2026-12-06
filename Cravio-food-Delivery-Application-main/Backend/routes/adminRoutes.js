import express from 'express';
import auth from '../middelware/auth.js';
import adminAuth from '../middelware/adminAuth.js';
import {
  getAllUsers,
  getAllRestaurants,
  getAllMenus,
  getAllOrders,
  getAllCarts,
  getAllPayments,
  getDatabaseStats,
  deleteAllData,
  deleteAllUsers,
  deleteAllRestaurants,
  deleteAllOrders,
  deleteUserById,
  deleteRestaurantById,
  getAllReviews,
  deleteReviewById,
  toggleReviewVisibility,
  markReviewFakeStatus,
  getAdminActivityLogs
} from '../controllers/adminController.js';

const router = express.Router();

/**
 * ADMIN ROUTES
 * All routes require authentication and admin role
 * Use: /api/admin/[endpoint]
 */

// ==================== GET ROUTES ====================

/**
 * GET /api/admin/users
 * Get all users
 */
router.get('/users', auth, adminAuth, getAllUsers);

/**
 * GET /api/admin/restaurants
 * Get all restaurants
 */
router.get('/restaurants', auth, adminAuth, getAllRestaurants);

/**
 * GET /api/admin/menus
 * Get all menus
 */
router.get('/menus', auth, adminAuth, getAllMenus);

/**
 * GET /api/admin/orders
 * Get all orders
 */
router.get('/orders', auth, adminAuth, getAllOrders);

/**
 * GET /api/admin/carts
 * Get all carts
 */
router.get('/carts', auth, adminAuth, getAllCarts);

/**
 * GET /api/admin/payments
 * Get all payments
 */
router.get('/payments', auth, adminAuth, getAllPayments);

/**
 * GET /api/admin/stats
 * Get database statistics and overview
 */
router.get('/stats', auth, adminAuth, getDatabaseStats);

// ==================== DELETE ROUTES ====================

/**
 * POST /api/admin/delete-all
 * Delete all data in database
 * Body: { confirmationCode: "DELETE_ALL_DATA_CONFIRM_2024" }
 * ⚠️ DANGEROUS - Requires confirmation code
 */
router.post('/delete-all', auth, adminAuth, deleteAllData);

/**
 * POST /api/admin/delete-users
 * Delete all users
 * Body: { confirmationCode: "DELETE_ALL_DATA_CONFIRM_2024" }
 */
router.post('/delete-users', auth, adminAuth, deleteAllUsers);

/**
 * POST /api/admin/delete-restaurants
 * Delete all restaurants
 * Body: { confirmationCode: "DELETE_ALL_DATA_CONFIRM_2024" }
 */
router.post('/delete-restaurants', auth, adminAuth, deleteAllRestaurants);

/**
 * POST /api/admin/delete-orders
 * Delete all orders
 * Body: { confirmationCode: "DELETE_ALL_DATA_CONFIRM_2024" }
 */
router.post('/delete-orders', auth, adminAuth, deleteAllOrders);

/**
 * DELETE /api/admin/user/:userId
 * Delete specific user by ID
 */
router.delete('/user/:userId', auth, adminAuth, deleteUserById);

/**
 * DELETE /api/admin/restaurant/:restaurantId
 * Delete specific restaurant by ID
 */
router.delete('/restaurant/:restaurantId', auth, adminAuth, deleteRestaurantById);

// ==================== REVIEW MANAGEMENT ====================

/**
 * GET /api/admin/reviews
 * Get all reviews with optional filters
 * Query params: limit, skip, filter (all|fake|hidden|reported)
 */
router.get('/reviews', auth, adminAuth, getAllReviews);

/**
 * DELETE /api/admin/review/:reviewId
 * Delete a review
 */
router.delete('/review/:reviewId', auth, adminAuth, deleteReviewById);

/**
 * PUT /api/admin/review/:reviewId/visibility
 * Hide or unhide a review
 * Body: { isHidden: true/false }
 */
router.put('/review/:reviewId/visibility', auth, adminAuth, toggleReviewVisibility);

/**
 * PUT /api/admin/review/:reviewId/fake-status
 * Mark review as fake or genuine
 * Body: { isFake: true/false, fakeReviewProbability: 0-1 }
 */
router.put('/review/:reviewId/fake-status', auth, adminAuth, markReviewFakeStatus);

/**
 * GET /api/admin/activity-logs
 * Get admin activity logs
 * Query params: limit, skip, adminId, action
 */
router.get('/activity-logs', auth, adminAuth, getAdminActivityLogs);

export default router;
