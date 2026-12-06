import User from '../models/user.js';
import Restaurant from '../models/restaurant.js';
import Menu from '../models/menu.js';
import Order from '../models/order.js';
import Cart from '../models/cart.js';
import Payment from '../models/payment.js';
import Review from '../models/review.js';
import AdminActivity from '../models/adminActivity.js';

/**
 * ADMIN CONTROLLER
 * Handles admin-only operations like data retrieval and deletion
 */

// ==================== GET ALL DATA ====================

/**
 * Get all users
 */
export const getAllUsers = async (req, res) => {
  try {
    const users = await User.find().select('-password -refreshToken');
    
    return res.status(200).json({
      message: 'All users retrieved successfully',
      totalUsers: users.length,
      users: users
    });
  } catch (err) {
    return res.status(500).json({
      message: 'Error retrieving users',
      error: err.message
    });
  }
};

/**
 * Get all restaurants
 */
export const getAllRestaurants = async (req, res) => {
  try {
    const restaurants = await Restaurant.find().populate('owner', 'name email');
    
    return res.status(200).json({
      message: 'All restaurants retrieved successfully',
      totalRestaurants: restaurants.length,
      restaurants: restaurants
    });
  } catch (err) {
    return res.status(500).json({
      message: 'Error retrieving restaurants',
      error: err.message
    });
  }
};

/**
 * Get all menus
 */
export const getAllMenus = async (req, res) => {
  try {
    const menus = await Menu.find().populate('restaurant_id', 'name');
    
    return res.status(200).json({
      message: 'All menus retrieved successfully',
      totalMenus: menus.length,
      menus: menus
    });
  } catch (err) {
    return res.status(500).json({
      message: 'Error retrieving menus',
      error: err.message
    });
  }
};

/**
 * Get all orders
 */
export const getAllOrders = async (req, res) => {
  try {
    const orders = await Order.find()
      .populate('user_id', 'name email')
      .populate('restaurant_id', 'name')
      .populate('items.menu_id', 'name price');
    
    return res.status(200).json({
      message: 'All orders retrieved successfully',
      totalOrders: orders.length,
      orders: orders
    });
  } catch (err) {
    return res.status(500).json({
      message: 'Error retrieving orders',
      error: err.message
    });
  }
};

/**
 * Get all carts
 */
export const getAllCarts = async (req, res) => {
  try {
    const carts = await Cart.find()
      .populate('user_id', 'name email')
      .populate('items.menu_id', 'name price');
    
    return res.status(200).json({
      message: 'All carts retrieved successfully',
      totalCarts: carts.length,
      carts: carts
    });
  } catch (err) {
    return res.status(500).json({
      message: 'Error retrieving carts',
      error: err.message
    });
  }
};

/**
 * Get all payments
 */
export const getAllPayments = async (req, res) => {
  try {
    const payments = await Payment.find()
      .populate('order_id', '_id amount status')
      .populate('user_id', 'name email');
    
    return res.status(200).json({
      message: 'All payments retrieved successfully',
      totalPayments: payments.length,
      payments: payments
    });
  } catch (err) {
    return res.status(500).json({
      message: 'Error retrieving payments',
      error: err.message
    });
  }
};

/**
 * Get database statistics/overview
 */
export const getDatabaseStats = async (req, res) => {
  try {
    const [userCount, restaurantCount, menuCount, orderCount, cartCount, paymentCount] = await Promise.all([
      User.countDocuments(),
      Restaurant.countDocuments(),
      Menu.countDocuments(),
      Order.countDocuments(),
      Cart.countDocuments(),
      Payment.countDocuments()
    ]);

    const totalRevenue = await Payment.aggregate([
      {
        $group: {
          _id: null,
          totalAmount: { $sum: '$amount' },
          successfulPayments: {
            $sum: { $cond: [{ $eq: ['$status', 'Success'] }, 1, 0] }
          }
        }
      }
    ]);

    return res.status(200).json({
      message: 'Database statistics retrieved successfully',
      statistics: {
        totalUsers: userCount,
        totalRestaurants: restaurantCount,
        totalMenus: menuCount,
        totalOrders: orderCount,
        totalCarts: cartCount,
        totalPayments: paymentCount,
        totalRevenue: totalRevenue.length > 0 ? totalRevenue[0].totalAmount : 0,
        successfulPayments: totalRevenue.length > 0 ? totalRevenue[0].successfulPayments : 0
      }
    });
  } catch (err) {
    return res.status(500).json({
      message: 'Error retrieving database statistics',
      error: err.message
    });
  }
};

// ==================== DELETE ALL DATA ====================

/**
 * Delete all data with confirmation
 * Requires confirmation password in body to prevent accidental deletion
 */
export const deleteAllData = async (req, res) => {
  try {
    const { confirmationCode } = req.body;

    // Require confirmation code to prevent accidental deletion
    const DELETION_CONFIRMATION_CODE = process.env.ADMIN_DELETE_CODE || 'DELETE_ALL_DATA_CONFIRM_2024';

    if (!confirmationCode) {
      return res.status(400).json({
        message: 'Confirmation code required to delete all data',
        error: 'Missing confirmationCode in request body'
      });
    }

    if (confirmationCode !== DELETION_CONFIRMATION_CODE) {
      return res.status(403).json({
        message: 'Invalid confirmation code',
        error: 'The confirmation code provided does not match'
      });
    }

    // Perform cascading deletes
    const deletionResults = {};

    try {
      deletionResults.payments = await Payment.deleteMany({});
      deletionResults.carts = await Cart.deleteMany({});
      deletionResults.orders = await Order.deleteMany({});
      deletionResults.menus = await Menu.deleteMany({});
      deletionResults.restaurants = await Restaurant.deleteMany({});
      deletionResults.users = await User.deleteMany({});
    } catch (deleteErr) {
      throw new Error(`Error during data deletion: ${deleteErr.message}`);
    }

    return res.status(200).json({
      message: 'All data deleted successfully',
      warning: 'This action cannot be undone!',
      deletedRecords: {
        users: deletionResults.users.deletedCount,
        restaurants: deletionResults.restaurants.deletedCount,
        menus: deletionResults.menus.deletedCount,
        orders: deletionResults.orders.deletedCount,
        carts: deletionResults.carts.deletedCount,
        payments: deletionResults.payments.deletedCount,
        totalDeleted: Object.values(deletionResults).reduce((sum, result) => sum + result.deletedCount, 0)
      }
    });
  } catch (err) {
    return res.status(500).json({
      message: 'Error deleting all data',
      error: err.message
    });
  }
};

/**
 * Delete all users
 */
export const deleteAllUsers = async (req, res) => {
  try {
    const { confirmationCode } = req.body;

    if (!confirmationCode) {
      return res.status(400).json({
        message: 'Confirmation code required',
        error: 'Missing confirmationCode in request body'
      });
    }

    const CONFIRMATION_CODE = process.env.ADMIN_DELETE_CODE || 'DELETE_ALL_DATA_CONFIRM_2024';

    if (confirmationCode !== CONFIRMATION_CODE) {
      return res.status(403).json({
        message: 'Invalid confirmation code',
        error: 'The confirmation code provided does not match'
      });
    }

    const result = await User.deleteMany({});

    return res.status(200).json({
      message: 'All users deleted successfully',
      deletedCount: result.deletedCount
    });
  } catch (err) {
    return res.status(500).json({
      message: 'Error deleting users',
      error: err.message
    });
  }
};

/**
 * Delete all restaurants
 */
export const deleteAllRestaurants = async (req, res) => {
  try {
    const { confirmationCode } = req.body;

    if (!confirmationCode) {
      return res.status(400).json({
        message: 'Confirmation code required',
        error: 'Missing confirmationCode in request body'
      });
    }

    const CONFIRMATION_CODE = process.env.ADMIN_DELETE_CODE || 'DELETE_ALL_DATA_CONFIRM_2024';

    if (confirmationCode !== CONFIRMATION_CODE) {
      return res.status(403).json({
        message: 'Invalid confirmation code',
        error: 'The confirmation code provided does not match'
      });
    }

    const result = await Restaurant.deleteMany({});

    return res.status(200).json({
      message: 'All restaurants deleted successfully',
      deletedCount: result.deletedCount
    });
  } catch (err) {
    return res.status(500).json({
      message: 'Error deleting restaurants',
      error: err.message
    });
  }
};

/**
 * Delete all orders
 */
export const deleteAllOrders = async (req, res) => {
  try {
    const { confirmationCode } = req.body;

    if (!confirmationCode) {
      return res.status(400).json({
        message: 'Confirmation code required',
        error: 'Missing confirmationCode in request body'
      });
    }

    const CONFIRMATION_CODE = process.env.ADMIN_DELETE_CODE || 'DELETE_ALL_DATA_CONFIRM_2024';

    if (confirmationCode !== CONFIRMATION_CODE) {
      return res.status(403).json({
        message: 'Invalid confirmation code',
        error: 'The confirmation code provided does not match'
      });
    }

    const result = await Order.deleteMany({});

    return res.status(200).json({
      message: 'All orders deleted successfully',
      deletedCount: result.deletedCount
    });
  } catch (err) {
    return res.status(500).json({
      message: 'Error deleting orders',
      error: err.message
    });
  }
};

/**
 * Delete specific user by ID
 */
export const deleteUserById = async (req, res) => {
  try {
    const adminId = req.user?.id;
    const { userId } = req.params;

    if (!userId) {
      return res.status(400).json({
        message: 'User ID required',
        error: 'Missing userId in request parameters'
      });
    }

    const user = await User.findById(userId);
    if (!user) {
      return res.status(404).json({
        message: 'User not found',
        error: `User with ID ${userId} does not exist`
      });
    }

    await User.findByIdAndDelete(userId);

    // Log admin activity
    await AdminActivity.create({
      admin: adminId,
      action: 'user_banned',
      targetType: 'user',
      targetId: userId,
      description: `Admin deleted user ${user.name} (${user.email})`,
      metadata: { user: user.toObject() },
      ipAddress: req.headers['x-forwarded-for'] || req.connection?.remoteAddress,
      userAgent: req.headers['user-agent']
    });

    return res.status(200).json({
      message: 'User deleted successfully',
      deletedUser: {
        id: user._id,
        name: user.name,
        email: user.email
      }
    });
  } catch (err) {
    return res.status(500).json({
      message: 'Error deleting user',
      error: err.message
    });
  }
};

/**
 * Delete specific restaurant by ID
 */
export const deleteRestaurantById = async (req, res) => {
  try {
    const adminId = req.user?.id;
    const { restaurantId } = req.params;

    if (!restaurantId) {
      return res.status(400).json({
        message: 'Restaurant ID required',
        error: 'Missing restaurantId in request parameters'
      });
    }

    const restaurant = await Restaurant.findById(restaurantId);
    if (!restaurant) {
      return res.status(404).json({
        message: 'Restaurant not found',
        error: `Restaurant with ID ${restaurantId} does not exist`
      });
    }

    await Restaurant.findByIdAndDelete(restaurantId);

    // Log admin activity
    await AdminActivity.create({
      admin: adminId,
      action: 'restaurant_deleted',
      targetType: 'restaurant',
      targetId: restaurantId,
      description: `Admin deleted restaurant ${restaurant.name}`,
      metadata: { restaurant: restaurant.toObject() },
      ipAddress: req.headers['x-forwarded-for'] || req.connection?.remoteAddress,
      userAgent: req.headers['user-agent']
    });

    return res.status(200).json({
      message: 'Restaurant deleted successfully',
      deletedRestaurant: {
        id: restaurant._id,
        name: restaurant.name,
        owner: restaurant.owner
      }
    });
  } catch (err) {
    return res.status(500).json({
      message: 'Error deleting restaurant',
      error: err.message
    });
  }
};

// ==================== REVIEW MANAGEMENT ====================

/**
 * Get all reviews
 */
export const getAllReviews = async (req, res) => {
  try {
    const { limit = 50, skip = 0, filter = 'all' } = req.query;
    
    let query = {};
    if (filter === 'fake') query.isFake = true;
    if (filter === 'hidden') query.isHidden = true;
    if (filter === 'reported') query.reports = { $gt: 0 };

    const reviews = await Review.find(query)
      .populate('user', 'name email')
      .populate('restaurant', 'name')
      .populate('menu', 'name')
      .populate('order', 'status')
      .sort({ createdAt: -1 })
      .limit(parseInt(limit))
      .skip(parseInt(skip));

    const total = await Review.countDocuments(query);

    return res.status(200).json({
      message: 'All reviews retrieved successfully',
      totalReviews: total,
      reviews: reviews
    });
  } catch (err) {
    return res.status(500).json({
      message: 'Error retrieving reviews',
      error: err.message
    });
  }
};

/**
 * Delete a review
 */
export const deleteReviewById = async (req, res) => {
  try {
    const adminId = req.user?.id;
    const { reviewId } = req.params;

    if (!reviewId) {
      return res.status(400).json({
        message: 'Review ID required',
        error: 'Missing reviewId in request parameters'
      });
    }

    const review = await Review.findById(reviewId);
    if (!review) {
      return res.status(404).json({
        message: 'Review not found',
        error: `Review with ID ${reviewId} does not exist`
      });
    }

    await Review.findByIdAndDelete(reviewId);

    // Log admin activity
    await AdminActivity.create({
      admin: adminId,
      action: 'review_deleted',
      targetType: 'review',
      targetId: reviewId,
      description: `Admin deleted review ${reviewId}`,
      metadata: { review: review.toObject() },
      ipAddress: req.headers['x-forwarded-for'] || req.connection?.remoteAddress,
      userAgent: req.headers['user-agent']
    });

    return res.status(200).json({
      message: 'Review deleted successfully',
      deletedReview: {
        id: review._id,
        rating: review.rating
      }
    });
  } catch (err) {
    return res.status(500).json({
      message: 'Error deleting review',
      error: err.message
    });
  }
};

/**
 * Hide/Unhide a review
 */
export const toggleReviewVisibility = async (req, res) => {
  try {
    const adminId = req.user?.id;
    const { reviewId } = req.params;
    const { isHidden } = req.body;

    if (!reviewId) {
      return res.status(400).json({
        message: 'Review ID required'
      });
    }

    const review = await Review.findById(reviewId);
    if (!review) {
      return res.status(404).json({
        message: 'Review not found'
      });
    }

    review.isHidden = isHidden !== undefined ? isHidden : !review.isHidden;
    await review.save();

    // Log admin activity
    await AdminActivity.create({
      admin: adminId,
      action: review.isHidden ? 'review_hidden' : 'review_restored',
      targetType: 'review',
      targetId: reviewId,
      description: `Admin ${review.isHidden ? 'hidden' : 'restored'} review ${reviewId}`,
      metadata: { isHidden: review.isHidden },
      ipAddress: req.headers['x-forwarded-for'] || req.connection?.remoteAddress,
      userAgent: req.headers['user-agent']
    });

    return res.status(200).json({
      message: `Review ${review.isHidden ? 'hidden' : 'restored'} successfully`,
      review: {
        id: review._id,
        isHidden: review.isHidden
      }
    });
  } catch (err) {
    return res.status(500).json({
      message: 'Error toggling review visibility',
      error: err.message
    });
  }
};

/**
 * Mark review as fake/genuine
 */
export const markReviewFakeStatus = async (req, res) => {
  try {
    const adminId = req.user?.id;
    const { reviewId } = req.params;
    const { isFake, fakeReviewProbability } = req.body;

    if (!reviewId) {
      return res.status(400).json({
        message: 'Review ID required'
      });
    }

    const review = await Review.findById(reviewId);
    if (!review) {
      return res.status(404).json({
        message: 'Review not found'
      });
    }

    review.isFake = isFake !== undefined ? isFake : !review.isFake;
    if (fakeReviewProbability !== undefined) {
      review.fakeReviewProbability = fakeReviewProbability;
    }
    if (review.isFake) {
      review.isHidden = true; // Auto-hide fake reviews
    }
    
    await review.save();

    // Log admin activity
    await AdminActivity.create({
      admin: adminId,
      action: 'review_approved',
      targetType: 'review',
      targetId: reviewId,
      description: `Admin marked review ${reviewId} as ${review.isFake ? 'fake' : 'genuine'}`,
      metadata: { isFake: review.isFake, fakeReviewProbability: review.fakeReviewProbability },
      ipAddress: req.headers['x-forwarded-for'] || req.connection?.remoteAddress,
      userAgent: req.headers['user-agent']
    });

    return res.status(200).json({
      message: `Review marked as ${review.isFake ? 'fake' : 'genuine'} successfully`,
      review: {
        id: review._id,
        isFake: review.isFake,
        fakeReviewProbability: review.fakeReviewProbability
      }
    });
  } catch (err) {
    return res.status(500).json({
      message: 'Error updating review fake status',
      error: err.message
    });
  }
};

/**
 * Get admin activity logs
 */
export const getAdminActivityLogs = async (req, res) => {
  try {
    const { limit = 100, skip = 0, adminId, action } = req.query;

    let query = {};
    if (adminId) query.admin = adminId;
    if (action) query.action = action;

    const logs = await AdminActivity.find(query)
      .populate('admin', 'name email')
      .sort({ createdAt: -1 })
      .limit(parseInt(limit))
      .skip(parseInt(skip));

    const total = await AdminActivity.countDocuments(query);

    return res.status(200).json({
      message: 'Admin activity logs retrieved successfully',
      totalLogs: total,
      logs: logs
    });
  } catch (err) {
    return res.status(500).json({
      message: 'Error retrieving admin activity logs',
      error: err.message
    });
  }
};
