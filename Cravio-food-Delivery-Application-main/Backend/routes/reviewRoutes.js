import express from 'express';
import {
  createReview,
  getRestaurantReviews,
  getMenuReviews,
  getMyReviews,
  upvoteReview,
  reportReview,
  replyToReview,
  updateReview,
  deleteReview,
  getReviewByOrder
} from '../controllers/reviewController.js';
import auth from '../middelware/auth.js';
import ownerAuth from '../middelware/ownerAuth.js';

const router = express.Router();

// Public routes (no auth required for viewing reviews)
router.get('/restaurant/:restaurantId', getRestaurantReviews);
router.get('/menu/:menuId', getMenuReviews);

// User routes
router.post('/', auth, createReview);
router.get('/my-reviews', auth, getMyReviews);
router.get('/order/:orderId', auth, getReviewByOrder);
router.put('/:reviewId', auth, updateReview);
router.delete('/:reviewId', auth, deleteReview);
router.post('/:reviewId/upvote', auth, upvoteReview);
router.post('/:reviewId/report', auth, reportReview);

// Restaurant owner routes
router.post('/:reviewId/reply', auth, ownerAuth, replyToReview);

export default router;
