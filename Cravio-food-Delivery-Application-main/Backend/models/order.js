import mongoose from "mongoose";

const orderItemSchema = new mongoose.Schema({
  menu: {
    type: mongoose.Schema.Types.ObjectId,
    ref: 'Menu',
    required: true,
  },
  quantity: {
    type: Number,
    required: true,
    default: 1,
  }
}, { _id: false });

const orderSchema = new mongoose.Schema({
  user: {
    type: mongoose.Schema.Types.ObjectId,
    ref: 'User',
    required: true,
    index: true
  },
  restaurant: {
    type: mongoose.Schema.Types.ObjectId,
    ref: 'Restaurant',
    required: true,
    index: true
  },
  items: [orderItemSchema],
  status: {
    type: String,
    enum: ['created', 'payment_done', 'order_accepted', 'out_for_delivery', 'delivered', 'cancelled'],
    default: 'created',
    index: true
  },
  total: {
    type: Number,
    required: true,
    default: 0
  },
  address: {
    type: String,
    required: true
  },
  payment: {
    type: mongoose.Schema.Types.ObjectId,
    ref: 'Payment',
    required: false
  },
  deliveredAt: {
    type: Date,
    required: false
  }
}, { timestamps: true });

//orderSchema.index({ _id: 1 });

const Order = mongoose.model('Order', orderSchema);
export default Order;
