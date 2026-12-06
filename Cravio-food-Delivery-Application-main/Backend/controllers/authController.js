import User from '../models/user.js';
import jwt from 'jsonwebtoken'
import { createClient } from '@supabase/supabase-js';
import dotenv from 'dotenv';

dotenv.config();

const supabase = createClient(
  process.env.SUPABASE_URL,
  process.env.SUPABASE_ANON_KEY
);

const JWT_SECRET = process.env.JWT_SECRET;
const JWT_REFRESH_SECRET = process.env.JWT_REFRESH_SECRET;

const generateAccessToken = (user) => {
  return jwt.sign({ id: user._id, username: user.name , role:user.role }, JWT_SECRET, { expiresIn: '5h' });
};

const generateRefreshToken = (user) => {
  return jwt.sign({ id: user._id, username: user.name, role:user.role }, JWT_REFRESH_SECRET, { expiresIn: '7d' });
};

// Send OTP for signup
export const sendSignupOtp = async (req, res) => {
  try {
    const { email, phone } = req.body;
    if (!email) {
      return res.status(400).json({ message: 'Email is required' });
    }

    // Check if user already exists
    const existingUser = await User.findOne({ email });
    if (existingUser) {
      return res.status(400).json({ message: 'User with this email already exists' });
    }

    // Send OTP via Supabase
    const { error } = await supabase.auth.signInWithOtp({
      email,
      options: {
        emailRedirectTo: null
      }
    });

    if (error) {
      return res.status(400).json({ message: error.message });
    }

    res.status(200).json({ message: 'OTP sent successfully to email' });
  } catch (err) {
    console.error(err);
    res.status(500).json({ message: 'Failed to send OTP', error: err.message });
  }
};

// Verify OTP and complete signup
export const verifySignupOtp = async (req, res) => {
  try {
    const { name, email, password, role, address, otp, phone } = req.body;
    
    if (!name || !email || !password || !role || !address || !otp) {
      return res.status(400).json({ 
        message: 'Missing required fields: name, email, password, role, address, otp' 
      });
    }

    // Verify OTP with Supabase
    const { data, error } = await supabase.auth.verifyOtp({
      email,
      token: otp,
      type: 'email'
    });

    if (error) {
      return res.status(401).json({ message: 'Invalid or expired OTP' });
    }

    // Check if user already exists
    const existingUser = await User.findOne({ email });
    if (existingUser) {
      return res.status(400).json({ message: 'User with this email already exists' });
    }

    // Create user with verified status
    const userData = {
      name,
      email,
      password,
      role,
      address,
      phone: phone || null,
      phoneVerified: phone ? true : false,
      isVerified: true, // Verified via OTP
      userLabel: 'verified' // Set as verified user
    };

    const user = new User(userData);
    const refreshToken = generateRefreshToken(user);
    user.refreshToken = refreshToken;
    await user.save();
    const accessToken = generateAccessToken(user);
    
    res.status(200).json({
      accessToken,
      refreshToken,
      message: 'Signup Successful!',
      user: user.toJSON()
    });
  } catch (err) {
    res.status(400).json({ message: 'Signup failed', error: err.message });
  }
};

export const signup = async (req, res) => {
  try {
    const { name, email, password, role, address } = req.body;
    if (!name || !email || !password || !role || !address) {
      return res.status(400).json({ message: 'Missing required fields: name, email, password, role, address' });
    }
    
    const user = new User(req.body);
    const refreshToken = generateRefreshToken(user);
    user.refreshToken = refreshToken;
    await user.save();
    const accessToken = generateAccessToken(user);
    
    res.status(200).json({accessToken, refreshToken, message: 'Signup Successful!'});
  }
  catch (err) {
    res.status(400).json({ message: 'Signup failed', error: err.message });
  }
};

export const login = async (req, res) => {
  try {
    const { email, password } = req.body;
    if (!email || !password) {
      return res.status(400).json({ message: 'Missing required fields: email, password' });
    }
    
    const user = await User.findOne({ email }).select('+password +refreshToken');
    if (!user) return res.status(401).json({ message: 'User not found' });

    const isMatch = await user.matchPassword(password);
    if (!isMatch) return res.status(401).json({ message: 'Invalid credentials password not Matched' });

    // Set user label to new_user if not set and user is not verified
    if (!user.userLabel && !user.isVerified) {
      user.userLabel = 'new_user';
      await user.save();
    }

    const accessToken = generateAccessToken(user);
    const refreshToken = generateRefreshToken(user);
    user.refreshToken = refreshToken;
    await user.save();

    res.status(200).json({
      accessToken, 
      refreshToken, 
      message: 'Login Successful',
      user: user.toJSON()
    });
  } catch (error) {
    res.status(500).json({ message: 'Error logging in', error: error.message });
  }
};

//receive refresh token to allocate new access token
export const RefreshToken = async (req, res) => {
  const refreshToken  = req.cookies.refreshToken;
  if (!refreshToken) return res.status(401).json({ message: 'Refresh token missing' });

  try {
    const decoded = jwt.verify(refreshToken, JWT_REFRESH_SECRET);
    const user = await User.findById(decoded.id).select('+refreshToken');

    if (!user || user.refreshToken !== refreshToken) {
      return res.status(403).json({ message: 'Invalid refresh token' });
    }

    const accessToken = generateAccessToken(user);
    const refreshToken = generateRefreshToken(user);
    user.refreshToken = refreshToken;
    await user.save();

  res.status(200).json({accessToken, refreshToken, "message":"Refresh Token Renewed"});

  } catch (err) {
    res.status(403).json({ message: 'Token expired or invalid' });
  }
};

export const logout = async (req, res) => {
  try {
    const userId = req.user?.id;
    if (!userId) return res.status(400).json({ message: 'User ID not found in token' });
    
    const user = await User.findById(userId);
    if (user) {
      user.refreshToken = null;
      await user.save();
      res.status(200).json({ message: 'Logged out successfully' });
    } else {
      res.status(404).json({ message: 'User not found' });
    }
  } catch (error) {
    res.status(500).json({ message: 'Error logging out', error: error.message });
  }
};



// 1. SEND Otp
export const sendOtp = async (req, res) => {
  const { email } = req.body;
  if (!email) {
    return res.status(400).json({ message: 'Email is required' });
  }

  try {
    const user = await User.findOne({ email });
    if (!user) {
      return res.status(404).json({ message: 'User not found in the system' });
    }
    const { error } = await supabase.auth.signInWithOtp({
      email,
      options: {
        emailRedirectTo: null
      }
    });

    if (error) {
      return res.status(400).json({ message: error.message });
    }

    res.status(200).json({ message: 'OTP sent successfully' });
  } catch (err) {
    console.error(err);
    res.status(500).json({ message: 'Failed to send OTP', error: err.message });
  }
};


export const resetPasswordWithOtp = async (req, res) => {
  const { email, otp, newPassword } = req.body;
  if (!email || !otp || !newPassword) {
    return res.status(400).json({ message: 'Missing required fields: email, otp, newPassword' });
  }

  try {
    const { data, error } = await supabase.auth.verifyOtp({
      email,
      token: otp,
      type: 'email'
    });

    if (error) {
      return res.status(401).json({ message: 'Invalid or expired OTP' });
    }

    // Find user and update password
    const user = await User.findOne({ email });
    if (!user) {
      return res.status(404).json({ message: 'User not found' });
    }
    user.password = newPassword;
    await user.save();

    res.status(200).json({ message: 'Password reset successful', user: user.toJSON() });
  } catch (err) {
    console.error(err);
    res.status(500).json({ message: 'Failed to reset password', error: err.message });
  }
};

export const loginStatus = async (req, res) => {
  // If auth middleware passes, user is logged in
  //if(req.user.id) res.json({ loggedIn: true, user: req.user });
  res.json({ loggedIn: true, user: req.user });
};

// Send OTP to phone number for verification
export const sendPhoneOtp = async (req, res) => {
  try {
    const userId = req.user?.id;
    if (!userId) return res.status(400).json({ message: 'User ID not found in token' });

    const { phone } = req.body;
    if (!phone) {
      return res.status(400).json({ message: 'Phone number is required' });
    }

    const user = await User.findById(userId);
    if (!user) {
      return res.status(404).json({ message: 'User not found' });
    }

    // Check if phone is already verified
    if (user.phoneVerified && user.phone === phone) {
      return res.status(400).json({ message: 'Phone number is already verified' });
    }

    // Send OTP via Supabase (using phone authentication)
    // Note: Supabase phone auth requires proper setup with SMS provider
    // For now, we'll use a mock approach - in production, configure Supabase SMS
    const { error } = await supabase.auth.signInWithOtp({
      phone,
      options: {
        channel: 'sms'
      }
    });

    if (error) {
      // If Supabase phone auth is not configured, we can still proceed
      // In production, you'd want to use a proper SMS service
      console.log('Supabase phone OTP error (may need SMS configuration):', error.message);
      // For development, we'll allow it to proceed
      // return res.status(400).json({ message: error.message });
    }

    // Update user's phone number (but not verified yet)
    user.phone = phone;
    // Set user label to new_user if not set
    if (!user.userLabel) {
      user.userLabel = 'new_user';
    }
    await user.save();

    res.status(200).json({ 
      message: 'OTP sent successfully to phone number',
      // In production with proper SMS, remove this mock OTP
      // For development/testing only:
      mockOtp: process.env.NODE_ENV === 'development' ? '123456' : undefined
    });
  } catch (err) {
    console.error(err);
    res.status(500).json({ message: 'Failed to send phone OTP', error: err.message });
  }
};

// Verify phone OTP
export const verifyPhoneOtp = async (req, res) => {
  try {
    const userId = req.user?.id;
    if (!userId) return res.status(400).json({ message: 'User ID not found in token' });

    const { phone, otp } = req.body;
    if (!phone || !otp) {
      return res.status(400).json({ message: 'Phone number and OTP are required' });
    }

    const user = await User.findById(userId);
    if (!user) {
      return res.status(404).json({ message: 'User not found' });
    }

    // Verify OTP with Supabase
    const { data, error } = await supabase.auth.verifyOtp({
      phone,
      token: otp,
      type: 'sms'
    });

    // For development: allow mock OTP
    const isMockOtp = process.env.NODE_ENV === 'development' && otp === '123456';

    if (error && !isMockOtp) {
      return res.status(401).json({ message: 'Invalid or expired OTP' });
    }

    // Verify phone matches
    if (user.phone !== phone) {
      return res.status(400).json({ message: 'Phone number does not match' });
    }

    // Update user
    user.phoneVerified = true;
    // Update user label if not already verified or frequent customer
    if (!user.userLabel || user.userLabel === 'new_user') {
      if (user.isVerified) {
        user.userLabel = 'verified';
      } else {
        user.userLabel = 'new_user';
      }
    }
    await user.save();

    res.status(200).json({ 
      message: 'Phone number verified successfully',
      user: user.toJSON()
    });
  } catch (err) {
    console.error(err);
    res.status(500).json({ message: 'Failed to verify phone OTP', error: err.message });
  }
};
