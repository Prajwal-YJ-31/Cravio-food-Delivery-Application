import Review from '../models/review.js';
import Order from '../models/order.js';
import User from '../models/user.js';
import Restaurant from '../models/restaurant.js';
import Menu from '../models/menu.js';
import AdminActivity from '../models/adminActivity.js';
import fetch from 'node-fetch';

// Helper function to get client IP
const getClientIp = (req) => {
  return req.headers['x-forwarded-for']?.split(',')[0] || 
         req.headers['x-real-ip'] || 
         req.connection?.remoteAddress || 
         req.socket?.remoteAddress ||
         'unknown';
};

// Helper function to calculate initial trust score
const calculateInitialTrustScore = async (userId, restaurantId, deviceId, ipAddress) => {
  let score = 0.5; // Base score

  // Check if user is verified
  const user = await User.findById(userId);
  if (user?.isVerified) {
    score += 0.2;
  }
  if (user?.userLabel === 'verified') {
    score += 0.1;
  }

  // Check for frequent customer
  if (user?.userLabel === 'frequent_customer') {
    score += 0.1;
  }

  // Check for review bursts (multiple reviews from same user/device/IP in short time)
  const oneHourAgo = new Date(Date.now() - 60 * 60 * 1000);
  const reviewBurstChecks = await Promise.all([
    Review.countDocuments({ 
      user: userId, 
      restaurant: restaurantId, 
      createdAt: { $gte: oneHourAgo } 
    }),
    deviceId ? Review.countDocuments({ 
      deviceId, 
      restaurant: restaurantId, 
      createdAt: { $gte: oneHourAgo } 
    }) : Promise.resolve(0),
    ipAddress ? Review.countDocuments({ 
      ipAddress, 
      restaurant: restaurantId, 
      createdAt: { $gte: oneHourAgo } 
    }) : Promise.resolve(0)
  ]);

  const [userReviews, deviceReviews, ipReviews] = reviewBurstChecks;
  
  // Penalize for review bursts
  if (userReviews > 2) score -= 0.2;
  if (deviceReviews > 3) score -= 0.3;
  if (ipReviews > 5) score -= 0.3;

  // Check user's order history with this restaurant
  const userOrders = await Order.countDocuments({ 
    user: userId, 
    restaurant: restaurantId 
  });
  if (userOrders > 5) {
    score += 0.1; // Frequent customer bonus
  }

  return Math.max(0, Math.min(1, score)); // Clamp between 0 and 1
};

// Function to analyze review with ML API
const analyzeReviewWithML = async (reviewData, userData, orderData) => {
  try {
    const mlApiUrl = process.env.ML_API_URL || 'http://localhost:8000/analyze-review';
    const apiKey = process.env.ML_API_KEY || 'default-api-key-change-in-production';

    // Prepare request data
    const analysisRequest = {
      review_id: reviewData._id.toString(),
      rating: reviewData.rating,
      comment: reviewData.comment,
      user_id: reviewData.user.toString(),
      restaurant_id: reviewData.restaurant.toString(),
      order_id: reviewData.order._id.toString(),
      device_id: reviewData.deviceId,
      ip_address: reviewData.ipAddress,
      user_metadata: {
        is_verified: userData.isVerified || false,
        user_label: userData.userLabel || null,
        account_age_days: userData.createdAt ? Math.floor((Date.now() - userData.createdAt.getTime()) / (1000 * 60 * 60 * 24)) : 0,
        total_orders: userData.totalOrders || 0,
        orders_with_restaurant: userData.ordersWithRestaurant || 0,
        average_rating_given: userData.averageRatingGiven || null,
      },
      review_metadata: {
        time_since_order_minutes: orderData.deliveredAt ? Math.floor((Date.now() - orderData.deliveredAt.getTime()) / (1000 * 60)) : 30,
        review_length: reviewData.comment ? reviewData.comment.length : 0,
        has_emoji: reviewData.comment ? /[\u{1F600}-\u{1F64F}]|[\u{1F300}-\u{1F5FF}]|[\u{1F680}-\u{1F6FF}]|[\u{1F1E0}-\u{1F1FF}]/u.test(reviewData.comment) : false,
        sentiment_score: null, // Will be calculated by ML API
      }
    };

    // Call ML API
    const response = await fetch(mlApiUrl, {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        'x-api-key': apiKey
      },
      body: JSON.stringify(analysisRequest)
    });

    if (!response.ok) {
      throw new Error(`ML API request failed: ${response.status}`);
    }

    const mlResult = await response.json();

    return {
      fake_probability: mlResult.fake_probability,
      trust_score: mlResult.trust_score,
      confidence: mlResult.confidence,
      is_fake: mlResult.is_fake,
      features: mlResult.features,
      model_version: mlResult.model_version,
      analyzed_at: new Date()
    };

  } catch (error) {
    console.error('Error analyzing review with ML API:', error);
    // Return fallback values if ML API fails
    return {
      fake_probability: 0.1, // Low probability of fake
      trust_score: reviewData.trustScore || 0.5,
      confidence: 0.5,
      is_fake: false,
      features: {},
      model_version: 'fallback',
      analyzed_at: new Date(),
      error: error.message
    };
  }
};

// Create review (called 30 minutes after order delivery)
export const createReview = async (req, res) => {
  try {
    const userId = req.user?.id;
    if (!userId) return res.status(400).json({ message: 'User ID not found in token' });

    const { orderId, rating, comment, menuId } = req.body;
    if (!orderId || !rating) {
      return res.status(400).json({ message: 'Order ID and rating are required' });
    }

    // Check if order exists and belongs to user
    const order = await Order.findById(orderId).populate('restaurant');
    if (!order) {
      return res.status(404).json({ message: 'Order not found' });
    }

    if (order.user.toString() !== userId) {
      return res.status(403).json({ message: 'You can only review your own orders' });
    }

    // Check if order is delivered
    if (order.status !== 'delivered') {
      return res.status(400).json({ message: 'Can only review delivered orders' });
    }

    // Check if review already exists for this order
    const existingReview = await Review.findOne({ order: orderId });
    if (existingReview) {
      return res.status(400).json({ message: 'Review already exists for this order' });
    }

    // Get device ID and IP
    const deviceId = req.headers['x-device-id'] || req.body.deviceId || null;
    const ipAddress = getClientIp(req);
    const userAgent = req.headers['user-agent'] || null;

    // Calculate initial trust score
    const trustScore = await calculateInitialTrustScore(
      userId,
      order.restaurant._id,
      deviceId,
      ipAddress
    );

    // Create review
    const reviewData = {
      order: orderId,
      user: userId,
      restaurant: order.restaurant._id,
      menu: menuId || null,
      rating,
      comment: comment || null,
      trustScore,
      deviceId,
      ipAddress,
      userAgent
    };

    const review = new Review(reviewData);
    await review.save();

    // Update user label if they're a frequent customer
    const userOrdersCount = await Order.countDocuments({
      user: userId,
      restaurant: order.restaurant._id
    });

    const user = await User.findById(userId);
    if (userOrdersCount >= 3 && !user?.userLabel) {
      user.userLabel='frequent_customer';
      await user.save();
      //await User.findByIdAndUpdate(userId, { userLabel: 'frequent_customer' });
    }

    // Analyze review with ML API
    const mlAnalysis = await analyzeReviewWithML(review, user, order);

    // Update review with ML analysis results
    await Review.findByIdAndUpdate(review._id, {
      fakeReviewProbability: mlAnalysis.fake_probability,
      trustScore: mlAnalysis.trust_score,
      confidence: mlAnalysis.confidence,
      isFake: mlAnalysis.is_fake,
      aiAnalysis: {
        analyzedAt: mlAnalysis.analyzed_at,
        modelVersion: mlAnalysis.model_version,
        features: mlAnalysis.features
      }
    });

    // AI analysis completed - trust score updated but no notification sent to review creator
    // The analysis results are stored in the database for admin review and trust scoring

    res.status(201).json({
      success: true,
      message: 'Review created successfully',
      review: await Review.findById(review._id).populate('user', 'name photo').populate('restaurant', 'name')
    });
  } catch (error) {
    res.status(500).json({ message: 'Error creating review', error: error.message });
  }
};

// Get reviews for a restaurant
export const getRestaurantReviews = async (req, res) => {
  try {
    const { restaurantId } = req.params;
    const { limit = 10, skip = 0, sortBy = 'trustScore', menuId } = req.query;

    if (!restaurantId) {
      return res.status(400).json({ message: 'Restaurant ID is required' });
    }

    const query = {
      restaurant: restaurantId,
      isHidden: false,
      isFake: false
    };

    if (menuId) {
      query.menu = menuId;
    }

    const sortOptions = {
      trustScore: { trustScore: -1, confidence: -1, createdAt: -1 },
      recent: { createdAt: -1 },
      rating: { rating: -1, trustScore: -1 }
    };

    const reviews = await Review.find(query)
      .populate('user', 'name photo userLabel isVerified')
      .populate('menu', 'name')
      .sort(sortOptions[sortBy] || sortOptions.trustScore)
      .limit(parseInt(limit))
      .skip(parseInt(skip));

    const total = await Review.countDocuments(query);

    // Calculate average rating
    const avgRating = await Review.aggregate([
      { $match: query },
      { $group: { _id: null, avgRating: { $avg: '$rating' }, count: { $sum: 1 } } }
    ]);

    res.json({
      success: true,
      reviews,
      total,
      averageRating: avgRating[0]?.avgRating || 0,
      totalReviews: avgRating[0]?.count || 0
    });
  } catch (error) {
    res.status(500).json({ message: 'Error fetching reviews', error: error.message });
  }
};

// Get reviews for a menu item
export const getMenuReviews = async (req, res) => {
  try {
    const { menuId } = req.params;
    const { limit = 10, skip = 0 } = req.query;

    if (!menuId) {
      return res.status(400).json({ message: 'Menu ID is required' });
    }

    const reviews = await Review.find({
      menu: menuId,
      isHidden: false,
      isFake: false
    })
      .populate('user', 'name photo userLabel isVerified')
      .populate('restaurant', 'name')
      .sort({ trustScore: -1, confidence: -1, createdAt: -1 })
      .limit(parseInt(limit))
      .skip(parseInt(skip));

    const total = await Review.countDocuments({ menu: menuId, isHidden: false, isFake: false });

    const avgRating = await Review.aggregate([
      { $match: { menu: menuId, isHidden: false, isFake: false } },
      { $group: { _id: null, avgRating: { $avg: '$rating' }, count: { $sum: 1 } } }
    ]);

    res.json({
      success: true,
      reviews,
      total,
      averageRating: avgRating[0]?.avgRating || 0,
      totalReviews: avgRating[0]?.count || 0
    });
  } catch (error) {
    res.status(500).json({ message: 'Error fetching menu reviews', error: error.message });
  }
};

// Get user's reviews
export const getMyReviews = async (req, res) => {
  try {
    const userId = req.user?.id;
    if (!userId) return res.status(400).json({ message: 'User ID not found in token' });

    const { limit = 20, skip = 0 } = req.query;

    const reviews = await Review.find({ user: userId })
      .populate('restaurant', 'name photo')
      .populate('menu', 'name photo')
      .populate('order', 'status total')
      .sort({ createdAt: -1 })
      .limit(parseInt(limit))
      .skip(parseInt(skip));

    const total = await Review.countDocuments({ user: userId });

    res.json({
      success: true,
      reviews,
      total
    });
  } catch (error) {
    res.status(500).json({ message: 'Error fetching your reviews', error: error.message });
  }
};

// Upvote a review
export const upvoteReview = async (req, res) => {
  try {
    const userId = req.user?.id;
    if (!userId) return res.status(400).json({ message: 'User ID not found in token' });

    const { reviewId } = req.params;
    const review = await Review.findById(reviewId);

    if (!review) {
      return res.status(404).json({ message: 'Review not found' });
    }

    // Check if user already upvoted
    const hasUpvoted = review.upvotedBy.includes(userId);
    
    if (hasUpvoted) {
      // Remove upvote
      review.upvotes = Math.max(0, review.upvotes - 1);
      review.upvotedBy = review.upvotedBy.filter(id => id.toString() !== userId);
    } else {
      // Add upvote
      review.upvotes += 1;
      review.upvotedBy.push(userId);
    }

    await review.save();

    res.json({
      success: true,
      message: hasUpvoted ? 'Upvote removed' : 'Review upvoted',
      upvotes: review.upvotes,
      hasUpvoted: !hasUpvoted
    });
  } catch (error) {
    res.status(500).json({ message: 'Error upvoting review', error: error.message });
  }
};

// Report a review
export const reportReview = async (req, res) => {
  try {
    const userId = req.user?.id;
    if (!userId) return res.status(400).json({ message: 'User ID not found in token' });

    const { reviewId } = req.params;
    const { reason = 'other' } = req.body;

    const review = await Review.findById(reviewId);
    if (!review) {
      return res.status(404).json({ message: 'Review not found' });
    }

    // Check if user already reported
    const alreadyReported = review.reportedBy.some(
      report => report.user.toString() === userId
    );

    if (alreadyReported) {
      return res.status(400).json({ message: 'You have already reported this review' });
    }

    // Add report
    review.reports += 1;
    review.reportedBy.push({
      user: userId,
      reason,
      reportedAt: new Date()
    });

    // Auto-hide if report threshold exceeded
    if (review.reports >= review.reportThreshold) {
      review.isHidden = true;
    }

    await review.save();

    res.json({
      success: true,
      message: 'Review reported successfully',
      reports: review.reports,
      isHidden: review.isHidden
    });
  } catch (error) {
    res.status(500).json({ message: 'Error reporting review', error: error.message });
  }
};

// Restaurant owner reply to review
export const replyToReview = async (req, res) => {
  try {
    const userId = req.user?.id;
    if (!userId) return res.status(400).json({ message: 'User ID not found in token' });

    const { reviewId } = req.params;
    const { reply } = req.body;

    if (!reply) {
      return res.status(400).json({ message: 'Reply text is required' });
    }

    const review = await Review.findById(reviewId).populate('restaurant');
    if (!review) {
      return res.status(404).json({ message: 'Review not found' });
    }

    // Check if user is the restaurant owner
    if (review.restaurant.owner.toString() !== userId) {
      return res.status(403).json({ message: 'Only restaurant owner can reply to reviews' });
    }

    review.ownerReply = {
      reply,
      repliedAt: new Date(),
      repliedBy: userId
    };

    await review.save();

    res.json({
      success: true,
      message: 'Reply added successfully',
      review: await Review.findById(reviewId).populate('user', 'name photo').populate('restaurant', 'name')
    });
  } catch (error) {
    res.status(500).json({ message: 'Error replying to review', error: error.message });
  }
};

// Update review (user can edit their own review)
export const updateReview = async (req, res) => {
  try {
    const userId = req.user?.id;
    if (!userId) return res.status(400).json({ message: 'User ID not found in token' });

    const { reviewId } = req.params;
    const { rating, comment } = req.body;

    const review = await Review.findById(reviewId);
    if (!review) {
      return res.status(404).json({ message: 'Review not found' });
    }

    if (review.user.toString() !== userId) {
      return res.status(403).json({ message: 'You can only edit your own reviews' });
    }

    if (rating !== undefined) review.rating = rating;
    if (comment !== undefined) review.comment = comment;

    await review.save();

    res.json({
      success: true,
      message: 'Review updated successfully',
      review: await Review.findById(reviewId).populate('user', 'name photo').populate('restaurant', 'name')
    });
  } catch (error) {
    res.status(500).json({ message: 'Error updating review', error: error.message });
  }
};

// Delete review (user can delete their own review)
export const deleteReview = async (req, res) => {
  try {
    const userId = req.user?.id;
    if (!userId) return res.status(400).json({ message: 'User ID not found in token' });

    const { reviewId } = req.params;

    const review = await Review.findById(reviewId);
    if (!review) {
      return res.status(404).json({ message: 'Review not found' });
    }

    if (review.user.toString() !== userId && !req.user.isAdmin) {
      return res.status(403).json({ message: 'You can only delete your own reviews' });
    }

    await Review.findByIdAndDelete(reviewId);

    res.json({
      success: true,
      message: 'Review deleted successfully'
    });
  } catch (error) {
    res.status(500).json({ message: 'Error deleting review', error: error.message });
  }
};

// Get review by order ID (check if review exists for order)
export const getReviewByOrder = async (req, res) => {
  try {
    const { orderId } = req.params;
    const userId = req.user?.id;

    const review = await Review.findOne({ order: orderId })
      .populate('user', 'name photo')
      .populate('restaurant', 'name')
      .populate('menu', 'name');

    if (!review) {
      return res.json({
        success: true,
        exists: false,
        canReview: true
      });
    }

    res.json({
      success: true,
      exists: true,
      review,
      canReview: review.user._id.toString() === userId
    });
  } catch (error) {
    res.status(500).json({ message: 'Error fetching review', error: error.message });
  }
};
