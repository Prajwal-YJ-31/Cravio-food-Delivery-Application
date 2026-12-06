import mongoose from "mongoose"
import bcrypt from "bcrypt"

const userSchema = new mongoose.Schema({
    name:{
        type:String,
        required:true
    },
    role: { type: String,
         enum: ['Restaurant Owner', 'User', 'Admin'] , 
         required: true
         },
    email:{
        type:String,
        required:true
    },
    phone: {
        type: String,
        required: false,
        unique: true,
        sparse: true
    },
    phoneVerified: {
        type: Boolean,
        default: false
    },
    isVerified: {
        type: Boolean,
        default: false
    },
    userLabel: {
        type: String,
        enum: ['verified', 'frequent_customer', 'new_user', null],
        default: null
    },
    photo:{
        type:String,
    },
    address:{
        type:String,
        required:true
    },
    password: { 
        type: String, 
        required: true, 
        select: false 
    },
    refreshToken: { 
        type: String, 
        select: false
     }
},{
    timestamps:true
    });

userSchema.pre('save', async function (next) {
  if (!this.isModified('password')) return next();
  this.password = await bcrypt.hash(this.password, 10);
  next();
});

// for login verification
userSchema.methods.matchPassword = async function (enteredPassword) {
  return await bcrypt.compare(enteredPassword, this.password);
};

userSchema.index({ name: 'text', email: 'text' });

// Hide sensitive fields
userSchema.methods.toJSON = function () {
  const obj = this.toObject();
  delete obj.password;
  delete obj.refreshToken;
  return obj;
};

//userSchema.index({ _id: 1 });

// Cascade delete: When user is deleted, delete restaurant if user is owner, and associated menus
userSchema.pre('findByIdAndDelete', async function(next) {
  const Restaurant = mongoose.model('Restaurant');
  const Menu = mongoose.model('Menu');
  
  try {
    // Find restaurant owned by this user
    const restaurant = await Restaurant.findOne({ owner: this.getFilter()._id });
    
    if (restaurant) {
      // Delete all menus associated with this restaurant
      await Menu.deleteMany({ restaurant_id: restaurant._id });
      // Delete the restaurant
      await Restaurant.deleteOne({ _id: restaurant._id });
    }
    
    next();
  } catch (error) {
    next(error);
  }
});

const User = mongoose.model('User',userSchema);
export default User;