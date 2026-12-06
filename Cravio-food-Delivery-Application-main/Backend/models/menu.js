import mongoose from "mongoose";

const menuSchema = new mongoose.Schema({
  restaurant_id: {
    type: mongoose.Schema.Types.ObjectId,
    ref: 'Restaurant',
    required: true,
  },
  name: {
    type: String,
    required: true,
  },
  price: {
    type: Number,
    required: true,
  },
  details: {
    type: String,
  },
    ratings: {
      type: Number,
      default: 0,
    },
    photo: {
      type: String,
    }
}, {
  timestamps: true,
});

menuSchema.index({ restaurant_id: 1 });

const Menu = mongoose.model('Menu', menuSchema);
export default Menu;
