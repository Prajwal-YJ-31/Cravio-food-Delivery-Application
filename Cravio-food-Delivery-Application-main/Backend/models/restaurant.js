import mongoose from "mongoose";

const restaurantSchema = new mongoose.Schema({
  name: {
    type: String,
    required: true,
  },
  address: {
    type: String,
    required: true,
  },
  
  owner: {
    type: mongoose.Schema.Types.ObjectId,
    ref: 'User',
    required: true,
  },
  photo: {
    type: String,
  },
  // New geo-location fields
  latitude: {
    type: Number,
  },
  longitude: {
    type: Number,
  },
  geohash: {
    type: String,
    index: true,
  },
  // GeoJSON location for precise geo-queries (Mongo 2dsphere)
  location: {
    type: {
      type: String,
      enum: ['Point'],
      default: 'Point',
    },
    coordinates: {
      type: [Number], // [lng, lat]
      index: '2dsphere',
    },
  },
  // Dine-in availability flag
  dineIn: {
    type: Boolean,
    default: false,
  },
  // Optional PAN details for restaurant owner verification linkage
  pan: {
    type: String,
  },
  panVerification: {
    status: {
      type: String,
      enum: ['pending', 'success', 'failed'],
      default: 'pending',
    },
    fullName: String,
    category: String,
    traceId: String,
    verifiedAt: Date,
  },
}, {
  timestamps: true,
});

restaurantSchema.index({ name: 1 });

// Cascade delete: When restaurant is deleted, delete all its menus
restaurantSchema.pre('findByIdAndDelete', async function(next) {
  const Menu = mongoose.model('Menu');
  
  try {
    // Delete all menus associated with this restaurant
    await Menu.deleteMany({ restaurant_id: this.getFilter()._id });
    next();
  } catch (error) {
    next(error);
  }
});

restaurantSchema.methods.toJSON = function () {
  const obj = this.toObject();
  delete obj.pan
  delete obj.panVerification
  delete obj.geohash
  delete obj.location
  return obj;
};

const Restaurant = mongoose.model('Restaurant', restaurantSchema);
export default Restaurant;
