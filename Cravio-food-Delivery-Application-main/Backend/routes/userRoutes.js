import express from 'express';
import {
  getUsers,
  getUser,
  createUser,
  updateUser,
  deleteUser
} from '../controllers/userController.js';
import auth from '../middelware/auth.js';

const router = express.Router();

router.get('/allusers', auth, getUsers);
router.get('/', auth, getUser);
router.put('/', auth, updateUser);
router.delete('/:id', auth, deleteUser);

export default router;
