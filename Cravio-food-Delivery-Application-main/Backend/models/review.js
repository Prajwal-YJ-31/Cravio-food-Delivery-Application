import mongoose from "mongoose";

const reviewSchema = new mongoose.Schema({
  order: {
    type: mongoose.Schema.Types.ObjectId,
    ref: 'Order',
    required: true,
    index: true
  },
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
  menu: {
    type: mongoose.Schema.Types.ObjectId,
    ref: 'Menu',
    required: false, // Optional for restaurant-level reviews
    index: true
  },
  rating: {
    type: Number,
    required: true,
    min: 1,
    max: 5
  },
  comment: {
    type: String,
    required: false,
    maxlength: 1000
  },
  // Trust score and fake review detection
  trustScore: {
    type: Number,
    default: 0.5, // Initial trust score (0-1)
    min: 0,
    max: 1
  },
  confidence: {
    type: Number,
    default: 0.5, // Confidence in genuineness (0-1)
    min: 0,
    max: 1
  },
  isFake: {
    type: Boolean,
    default: false
  },
  fakeReviewProbability: {
    type: Number,
    default: 0,
    min: 0,
    max: 1
  },
  // Review metadata for abuse detection
  deviceId: {
    type: String,
    required: false
  },
  ipAddress: {
    type: String,
    required: false
  },
  userAgent: {
    type: String,
    required: false
  },
  // Review engagement
  upvotes: {
    type: Number,
    default: 0
  },
  upvotedBy: [{
    type: mongoose.Schema.Types.ObjectId,
    ref: 'User'
  }],
  reports: {
    type: Number,
    default: 0
  },
  reportedBy: [{
    user: {
      type: mongoose.Schema.Types.ObjectId,
      ref: 'User'
    },
    reason: {
      type: String,
      enum: ['spam', 'inappropriate', 'fake', 'other']
    },
    reportedAt: {
      type: Date,
      default: Date.now
    }
  }],
  reportThreshold: {
    type: Number,
    default: 5 // Auto-hide if reports exceed this
  },
  isHidden: {
    type: Boolean,
    default: false
  },
  // Restaurant owner reply
  ownerReply: {
    reply: {
      type: String,
      maxlength: 500
    },
    repliedAt: {
      type: Date
    },
    repliedBy: {
      type: mongoose.Schema.Types.ObjectId,
      ref: 'User'
    }
  },
  // Review burst detection
  reviewBurstFlag: {
    type: Boolean,
    default: false
  },
  reviewBurstDetails: {
    reviewsInTimeframe: {
      type: Number,
      default: 0
    },
    timeframe: {
      type: String // e.g., "1h", "24h"
    }
  },
  // AI model metadata
  aiAnalysis: {
    analyzedAt: {
      type: Date
    },
    modelVersion: {
      type: String
    },
    features: {
      type: mongoose.Schema.Types.Mixed // Store feature vector
    }
  }
}, {
  timestamps: true
});

// Indexes for efficient queries
reviewSchema.index({ restaurant: 1, trustScore: -1, isHidden: 1 });
reviewSchema.index({ menu: 1, trustScore: -1, isHidden: 1 });
reviewSchema.index({ user: 1, createdAt: -1 });
reviewSchema.index({ order: 1 }, { unique: true }); // One review per order
reviewSchema.index({ createdAt: -1 });
reviewSchema.index({ trustScore: -1, confidence: -1 });

// Compound index for review burst detection
reviewSchema.index({ user: 1, restaurant: 1, createdAt: -1 });
reviewSchema.index({ deviceId: 1, restaurant: 1, createdAt: -1 });
reviewSchema.index({ ipAddress: 1, restaurant: 1, createdAt: -1 });

const Review = mongoose.model('Review', reviewSchema);
export default Review;
