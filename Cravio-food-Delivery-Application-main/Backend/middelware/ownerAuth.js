import jwt from 'jsonwebtoken';

/**
 * Middleware to verify Restaurant Owner role
 * Should be used after the regular auth middleware
 */
const ownerAuth = async (req, res, next) => {
  try {
    const user = req.user;

    if (!user) {
      return res.status(401).json({ 
        message: 'Unauthorized - No user found in token',
        error: 'User not authenticated'
      });
    }

    // Check if user has Restaurant Owner role
    if (user.role !== 'Restaurant Owner') {
      return res.status(403).json({ 
        message: 'Forbidden - Restaurant owner access required',
        error: `User role '${user.role}' does not have owner privileges` 
      });
    }

    // User is owner, proceed to next middleware
    next();
  } catch (err) {
    return res.status(500).json({ 
      message: 'Error in owner authentication',
      error: err.message 
    });
  }
};

export default ownerAuth;
