import express from 'express';
import {
  signup,
  login,
  RefreshToken,
  logout,
  sendOtp,
  resetPasswordWithOtp,
  loginStatus,
  sendSignupOtp,
  verifySignupOtp,
  sendPhoneOtp,
  verifyPhoneOtp
} from '../controllers/authController.js';
import auth from '../middelware/auth.js';

const router = express.Router();


router.post('/signup', signup);
router.post('/signup/send-otp', sendSignupOtp);
router.post('/signup/verify-otp', verifySignupOtp);
router.post('/login', login);
router.post('/refresh', RefreshToken);
router.post('/logout', auth, logout);
router.post('/send-otp', sendOtp);
router.post('/reset-password', resetPasswordWithOtp);
router.post('/phone/send-otp', auth, sendPhoneOtp);
router.post('/phone/verify-otp', auth, verifyPhoneOtp);
router.get('/status', auth, loginStatus);
export default router;
