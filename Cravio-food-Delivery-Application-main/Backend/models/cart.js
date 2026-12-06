import mongoose from "mongoose";

const cartItemSchema = new mongoose.Schema({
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

const cartSchema = new mongoose.Schema({
  user: {
    type: mongoose.Schema.Types.ObjectId,
    ref: 'User',
    required: true,
    index: true
  },
  items: [cartItemSchema],
  restaurant: {
    type: mongoose.Schema.Types.ObjectId,
    ref: 'Restaurant',
    required: true,
    index: true
  },
  status: {
    type: String,
    enum: ['progress', 'checked out'],
    default: 'progress',
    index: true
  },
  total: {
    type: Number,
    required: true,
    default: 0
  }
}, { timestamps: true });


const Cart = mongoose.model('Cart', cartSchema);
export default Cart;
