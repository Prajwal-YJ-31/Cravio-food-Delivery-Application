import jwt from 'jsonwebtoken';

/**
 * Middleware to verify Admin role
 * Should be used after the regular auth middleware
 */
const adminAuth = async (req, res, next) => {
  try {
    const user = req.user;

    if (!user) {
      return res.status(401).json({ 
        message: 'Unauthorized - No user found in token',
        error: 'User not authenticated'
      });
    }

    // Check if user has Admin role
    if (user.role !== 'Admin') {
      return res.status(403).json({ 
        message: 'Forbidden - Admin access required',
        error: `User role '${user.role}' does not have admin privileges` 
      });
    }

    // User is admin, proceed to next middleware
    next();
  } catch (err) {
    return res.status(500).json({ 
      message: 'Error in admin authentication',
      error: err.message 
    });
  }
};

export default adminAuth;
