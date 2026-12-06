import Order from '../models/order.js';
import Payment from '../models/payment.js';
import Cart from '../models/cart.js';
import Restaurant from '../models/restaurant.js';
import { checkOrderForReviewEligibility } from '../services/reviewScheduler.js';

// Get socket.io instance from app
const getIO = (req) => {
  return req.app.get('io');
};

export const getOrders = async (req, res) => {
  try {
    const userId = req.user?.id;
    if (!userId) return res.status(400).json({ message: 'User ID not found in token' });
    
    if (!req.user.isAdmin) {
      const orders = await Order.find({ user: userId }).populate('items.menu').populate('payment');
      return res.json(orders);
    }
    const orders = await Order.find();
    res.json({success:true, orders: orders});
  } catch (error) {
    res.status(500).json({ message: 'Error fetching orders', error: error.message });
  }
};
//get orders for restaurant if restaurant user - only show orders with successful payments
export const getOrdersForRestaurant = async (req, res) => {
  try {
    const id = req.user?.id;
    if (!id) return res.status(400).json({ message: 'User ID not found in token' });
    
    const restaurant = await Restaurant.findOne({ owner: id });
    if (!restaurant) return res.status(404).json({ message: 'Restaurant not found for this user' });
    const orders = await Order.find({ restaurant: restaurant._id })
      .populate('items.menu');
    //if(orders.length > 0) return res.json({success:true, orders:orders, message:"you have zero orders"});
    
    // Filter to show only orders with completed payments
    const filteredOrders = orders.filter(order => 
      order.payment
    );
    
    res.json({success:true, orders:filteredOrders});
  } catch (error) {
    res.status(500).json({ message: 'Error fetching restaurant orders', error: error.message });
  }
};


export const getOrder = async (req, res) => {
  try {
    const { id } = req.params;
    if (!id) return res.status(400).json({ message: 'Order ID is required' });
    
    const order = await Order.findById(id)
      .populate('items.menu')
      .populate('payment');

    if (!order) return res.status(404).json({ message: 'Order not found' });
    res.json({success:true, order:order});
  } catch (error) {
    res.status(500).json({ message: 'Error fetching order', error: error.message });
  }
};

export const createOrder = async (req, res) => {
  try {
    const { user, restaurant, items, total, address } = req.body;
    if (!user || !restaurant || !items || !total || !address) {
      return res.status(400).json({ message: 'Missing required fields: user, restaurant, items, total, address' });
    }
    
    const order = new Order(req.body);
    await order.save();
    // Create payment record
    const payment = new Payment({ order: order._id, transactionId: req.body.transactionId });
    await payment.save();
    res.status(201).json({ success:true,order:order, payment:payment });
  } catch (error) {
    res.status(400).json({ message: 'Error creating order', error: error.message });
  }
};

export const updateOrder = async (req, res) => {
  try {
    const { id } = req.params;
    if (!id) return res.status(400).json({ message: 'Order ID is required' });
    if (!req.body || Object.keys(req.body).length === 0) {
      return res.status(400).json({ message: 'Request body cannot be empty' });
    }
    
    const order = await Order.findByIdAndUpdate(id, req.body, { new: true });
    if (!order) return res.status(404).json({ message: 'Order not found' });
    res.json({success:true, order:order});
  } catch (error) {
    res.status(400).json({ message: 'Error updating order', error: error.message });
  }
};

export const deleteOrder = async (req, res) => {
  try {
    const { id } = req.params;
    if (!id) return res.status(400).json({ message: 'Order ID is required' });
    
    const order = await Order.findByIdAndDelete(id);
    if (!order) return res.status(404).json({ message: 'Order not found' });
    res.json({ message: 'Order deleted successfully' });
  } catch (error) {
    res.status(500).json({ message: 'Error deleting order', error: error.message });
  }
};

export const updateOrderStatus = async (req, res) => {
  try {
    const { id } = req.params;
    const { status } = req.body;
    
    if (!id) return res.status(400).json({ message: 'Order ID is required' });
    if (!status) return res.status(400).json({ message: 'Status is required' });
    
    const validStatuses = ['created', 'payment_done', 'order_accepted', 'out_for_delivery', 'delivered', 'cancelled'];
    if (!validStatuses.includes(status)) {
      return res.status(400).json({ message: `Invalid status. Valid statuses: ${validStatuses.join(', ')}` });
    }
    
    const order = await Order.findById(id);
    if (!order) return res.status(404).json({ message: 'Order not found' });    
    order.status = status;
    
    // Set deliveredAt timestamp when order is delivered
    if (status === 'delivered' && !order.deliveredAt) {
      order.deliveredAt = new Date();
      // Schedule review prompt check for 30 minutes later
      const io = getIO(req);
      checkOrderForReviewEligibility(order._id, io);
    }
    
    await order.save();
    res.json({ message: 'Order status updated', order });
  } catch (error) {
    res.status(400).json({ message: 'Error updating order status', error: error.message });
  }
};  


// Phase 1: Create order
export const checkout = async (req, res) => {
  try {
    const userId = req.user?.id;
    if (!userId) return res.status(400).json({ message: 'User ID not found in token' });
    
    const { address } = req.body;
    if (!address) return res.status(400).json({ message: 'Address is required' });

    const cart = await Cart.findOne({ user: userId }).populate('items.menu');
    if (!cart || cart.items.length === 0) return res.status(400).json({ message: 'Cart is empty' });

    // Create order with 'created' status
    const order = new Order({
      user: userId,
      restaurant: cart.restaurant,
      items: cart.items,
      total: cart.total,
      address,
      status: 'created'
    });
    await order.save();

    // Delete cart
    await Cart.findByIdAndDelete(cart._id);

    res.status(201).json({
      success:true,
      message: 'Order created successfully',
      order_id: order._id,
      total: order.total,
      order:order
    });
  } catch (error) {
    res.status(500).json({ message: 'Error creating order', error: error.message });
  }
};

// Phase 2: Process payment
export const processPayment = async (req, res) => {
  try {
    const { order_id, amount, paymentType } = req.body;
    
    // Validate inputs
    if (!order_id || !amount || !paymentType) {
      return res.status(400).json({ 
        message: 'order_id, amount, and paymentType are required' 
      });
    }

    // Find order
    const order = await Order.findById(order_id);
    if (!order) {
      return res.status(404).json({ message: 'Order not found' });
    }

    // Check order status
    if (order.status !== 'created') {
      return res.status(400).json({ 
        message: `Order status must be 'created', current status: ${order.status}` 
      });
    }

    // Verify amount matches order total
    if (amount !== order.total) {
      return res.status(400).json({ 
        message: `Amount mismatch. Expected: ${order.total}, Received: ${amount}` 
      });
    }

    // Generate transaction id
    const transactionId = 'TXN' + Date.now() + Math.random().toString(36).substr(2, 9);

    // Create payment record
    const payment = new Payment({
      order: order._id,
      transactionId,
      amount,
      paymentType,
      status: 'completed'
    });
    await payment.save();

    // Update order status to 'payment_done' and link payment
    order.status = 'payment_done';
    order.payment = payment._id;
    await order.save();

    res.status(200).json({
      success:true,
      message: 'Payment processed successfully',
      order_id: order._id,
      payment_id: payment._id,
      transactionId:transactionId,
      order_status: order.status,
      payment_status: payment.status
    });
  } catch (error) {
    res.status(500).json({ message: 'Error processing payment', error: error.message });
  }
};
