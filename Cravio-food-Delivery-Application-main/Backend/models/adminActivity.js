import mongoose from "mongoose";

const adminActivitySchema = new mongoose.Schema({
  admin: {
    type: mongoose.Schema.Types.ObjectId,
    ref: 'User',
    required: true,
    index: true
  },
  action: {
    type: String,
    required: true,
    enum: [
      'review_deleted',
      'review_hidden',
      'review_restored',
      'review_approved',
      'user_banned',
      'user_unbanned',
      'restaurant_deleted',
      'restaurant_approved',
      'order_cancelled',
      'order_refunded',
      'system_config_changed',
      'other'
    ]
  },
  targetType: {
    type: String,
    enum: ['review', 'user', 'restaurant', 'order', 'menu', 'system', 'other']
  },
  targetId: {
    type: mongoose.Schema.Types.ObjectId,
    required: false
  },
  description: {
    type: String,
    required: true
  },
  metadata: {
    type: mongoose.Schema.Types.Mixed // Store additional context
  },
  ipAddress: {
    type: String
  },
  userAgent: {
    type: String
  }
}, {
  timestamps: true
});

adminActivitySchema.index({ admin: 1, createdAt: -1 });
adminActivitySchema.index({ action: 1, createdAt: -1 });
adminActivitySchema.index({ targetType: 1, targetId: 1 });

const AdminActivity = mongoose.model('AdminActivity', adminActivitySchema);
export default AdminActivity;
