import cron from 'node-cron';
import Order from '../models/order.js';
import Review from '../models/review.js';
import User from '../models/user.js';

/**
 * Review Scheduler Service
 * Checks for delivered orders that are 30 minutes old and haven't been reviewed
 * Sends real-time notification via Socket.IO to users to review their orders
 */

// Run every 5 minutes to check for orders eligible for review
const scheduleReviewPrompts = (io) => {
  cron.schedule('*/5 * * * *', async () => {
    try {
      console.log('[Review Scheduler] Checking for orders eligible for review...');
      
      // Find orders that were delivered 30 minutes ago (with 5 minute window)
      const thirtyMinutesAgo = new Date(Date.now() - 30 * 60 * 1000);
      const thirtyFiveMinutesAgo = new Date(Date.now() - 35 * 60 * 1000);

      const eligibleOrders = await Order.find({
        status: 'delivered',
        deliveredAt: {
          $gte: thirtyFiveMinutesAgo,
          $lte: thirtyMinutesAgo
        }
      }).populate('user', 'name email').populate('restaurant', 'name');

      console.log(`[Review Scheduler] Found ${eligibleOrders.length} eligible orders`);

      for (const order of eligibleOrders) {
        // Check if review already exists
        const existingReview = await Review.findOne({ order: order._id });
        if (existingReview) {
          continue; // Skip if review already exists
        }

        // Check if order has been delivered for at least 30 minutes
        const deliveredAt = order.deliveredAt || order.updatedAt;
        const timeSinceDelivery = Date.now() - deliveredAt.getTime();
        const thirtyMinutes = 30 * 60 * 1000;

        if (timeSinceDelivery >= thirtyMinutes) {
          console.log(`[Review Scheduler] Order ${order._id} is eligible for review`);
          
          // Send real-time notification via Socket.IO
          if (io && order.user && order.user._id) {
            io.to(`user_${order.user._id}`).emit('review_prompt', {
              type: 'review_prompt',
              orderId: order._id.toString(),
              orderTotal: order.total,
              restaurantName: order.restaurant?.name || 'Restaurant',
              message: 'Your order has been delivered! Please share your experience.',
              timestamp: new Date().toISOString(),
            });
            
            console.log(`[Review Scheduler] Sent review prompt notification to user ${order.user._id} for order ${order._id}`);
          }
        }
      }

      console.log('[Review Scheduler] Review prompt check completed');
    } catch (error) {
      console.error('[Review Scheduler] Error:', error);
    }
  });
};

// Alternative: Check orders when status changes to delivered
export const checkOrderForReviewEligibility = async (orderId, io) => {
  try {
    const order = await Order.findById(orderId).populate('user', 'name email').populate('restaurant', 'name');
    if (!order || order.status !== 'delivered') {
      return;
    }

    // Schedule a check for 30 minutes from now
    setTimeout(async () => {
      const orderCheck = await Order.findById(orderId).populate('user', 'name email').populate('restaurant', 'name');
      if (!orderCheck || orderCheck.status !== 'delivered') {
        return;
      }

      const existingReview = await Review.findOne({ order: orderId });
      if (!existingReview) {
        // Order is eligible for review
        console.log(`[Review Scheduler] Order ${orderId} is now eligible for review`);
        
        // Send real-time notification via Socket.IO
        if (io && orderCheck.user && orderCheck.user._id) {
          io.to(`user_${orderCheck.user._id}`).emit('review_prompt', {
            type: 'review_prompt',
            orderId: orderCheck._id.toString(),
            orderTotal: orderCheck.total,
            restaurantName: orderCheck.restaurant?.name || 'Restaurant',
            message: 'Your order has been delivered! Please share your experience.',
            timestamp: new Date().toISOString(),
          });
          
          console.log(`[Review Scheduler] Sent review prompt notification to user ${orderCheck.user._id} for order ${orderId}`);
        }
      }
    }, 30 * 60 * 1000); // 30 minutes
  } catch (error) {
    console.error('[Review Scheduler] Error checking order eligibility:', error);
  }
};

export default scheduleReviewPrompts;
